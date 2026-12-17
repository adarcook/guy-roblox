import copy
from array import array
import hashlib
import io
import json
import math
import os
from pathlib import Path
import runpy
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch
import wave


sys.path.insert(0, str(Path("scripts").resolve()))
import voice
import voice_assets as assets
import voice_watch as watcher
import bluetts


APPROVED = {
    "alef": "ʔˈalef", "bet": "bˈet", "gimel": "ɡˈimel", "lion": "ʔaʁjˈe",
    "sun": "ʃˈemeʃ", "airplane": "ʔaviʁˈon", "balloon": "balˈon", "house": "bˈajit",
    "camel": "ɡamˈal", "guitar": "ɡitˈaʁa", "mem": "mˈem", "water": "mˈajim",
    "gift": "matanˈa", "shin": "ʃˈin", "shalom": "ʃalˈom",
}


def wav(rate=44100, values=(1000, -1000), seconds=.2):
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as audio:
        audio.setparams((1, 2, rate, 0, "NONE", ""))
        audio.writeframes(struct.pack("<" + "h" * len(values), *values) * int(rate * seconds / len(values)))
    return buffer.getvalue()


def fake_engine(recipe, clip, path):
    path.write_bytes(wav(recipe["sample_rate"]))


class VoiceTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.cache = Path(temp.name)
        self.data = voice.catalog(voice.CATALOG.read_bytes())
        self.recipe = self.data["synthesis"]
        self.pending = "lion_find"

    def fixture_approval(self, key):
        clip = self.data["clips"][key]
        original = self.cache / "pronunciation-test" / (key + ".wav")
        original.parent.mkdir(exist_ok=True)
        original.write_bytes(wav())
        clip["approval"] = {
            "file": original.name, "wav_sha256": voice.file_hash(original),
            "recipe_sha256": voice.recipe_hash(self.recipe, clip),
        }
        return original

    def test_catalog_and_approved_words(self):
        for raw in ['{"a":"א","a":"ב"}', '{"../x":"א"}', '{"a":""}', '{"x":"$()"}']:
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                voice.catalog(raw)
        clips = self.data["clips"]
        self.assertEqual({key: clips[key]["phonemes"] for key in APPROVED}, APPROVED)
        for key in ("lion_intro", "lion_question", "lion_success"):
            self.assertIn(clips["alef"]["phonemes"], clips[key]["phonemes"])
        for key in ("balloon_intro", "balloon_question", "balloon_success"):
            self.assertIn(clips["bet"]["phonemes"], clips[key]["phonemes"])
        for key in ("camel_intro", "camel_question", "camel_success"):
            self.assertIn(clips["gimel"]["phonemes"], clips[key]["phonemes"])
        for word in ("lion", "balloon", "camel"):
            self.assertIn(clips[word]["phonemes"], clips[word + "_success"]["phonemes"])
        for key in APPROVED:
            self.assertIsNotNone(voice.current_approval(self.recipe, clips[key]))
        self.assertEqual(clips["bet"]["approval"]["file"], "bet_1.wav")
        self.assertEqual(clips["bet"]["approval"]["wav_sha256"],
                         "7c9c9bebbe1509a7c5e6e834503a964b37776797d78d0748a174789f58f5dd20")
        reviewed = {"welcome", "retry", "reward"} | {
            f"{item}_{event}" for item in ("lion", "balloon", "camel")
            for event in ("intro", "question", "success")
        }
        world_one = {
            clip_id for events in self.data["chapters"].values() for clip_id in events.values()
        }
        self.assertEqual(len(world_one), 27)
        reviewed |= world_one
        for key in world_one:
            with self.subTest(reviewed_world_one=key):
                self.assertIsNotNone(voice.current_approval(self.recipe, clips[key]))
        for key in reviewed:
            self.assertIsNotNone(voice.current_approval(self.recipe, clips[key]))
        self.assertFalse(any("approval" in clip for key, clip in clips.items() if key not in APPROVED and key not in reviewed))
        self.assertEqual(self.recipe["speed"], .65)
        self.assertFalse(self.recipe["normalize_text"])
        self.assertEqual(self.recipe["subtype"], "PCM_16")

    def test_world_one_chapters_reference_narration_events(self):
        chapters = self.data["chapters"]
        self.assertEqual(set(chapters), {"forest", "sky_islands", "treasure_desert", "final_castle"})
        for events in chapters.values():
            self.assertTrue(events)
            self.assertTrue(all(clip in self.data["clips"] for clip in events.values()))
        self.assertIn("letter", chapters["forest"])
        self.assertIn("hero_rescue", chapters["sky_islands"])
        self.assertIn("ability_guidance", chapters["treasure_desert"])
        self.assertIn("mixed_recognition", chapters["final_castle"])

    def test_cache_identity_and_invalidation(self):
        engine = Mock(side_effect=fake_engine)
        key = self.pending
        original = self.data["clips"][key]
        for _ in range(2):
            voice.render(self.data, self.cache, [key], engine)
        self.data["clips"]["alias"] = original
        voice.render(self.data, self.cache, ["alias"], engine)
        self.assertEqual(engine.call_count, 1)
        for field, value in {"speed": .66, "style": "voices/other.json", "steps": 6,
                             "revision": "a" * 40, "normalize_text": True}.items():
            altered = copy.deepcopy(self.data)
            altered["synthesis"][field] = value
            voice.render(altered, self.cache, [key], engine)
        for field, value in {"text": "חדש", "phonemes": "mˈajim"}.items():
            altered = copy.deepcopy(self.data)
            altered["clips"][key][field] = value
            voice.render(altered, self.cache, [key], engine)
        self.assertEqual(engine.call_count, 8)

    def test_per_clip_speed_preserves_existing_approval_recipe(self):
        approved = self.data["clips"]["bet"]
        original_hash = voice.recipe_hash(self.recipe, approved)
        sample = self.data["clips"]["sky_treasure_story"]
        sample["speed"] = .85
        self.assertEqual(self.recipe["speed"], .65)
        self.assertEqual(voice.settings(self.recipe, sample)["synthesis"]["speed"], .85)
        self.assertEqual(voice.recipe_hash(self.recipe, approved), original_hash)
        self.assertNotEqual(voice.recipe_hash(self.recipe, sample),
                            voice.recipe_hash(self.recipe, {**sample, "speed": .65}))
        for invalid in (0, 3.1, True):
            changed = copy.deepcopy(self.data)
            changed["clips"]["sky_treasure_story"]["speed"] = invalid
            with self.subTest(invalid=invalid), self.assertRaisesRegex(ValueError, "clip speed"):
                voice.catalog(voice.serialize(changed))

    def test_loudness_normalization_targets_active_rms_without_clipping(self):
        path = self.cache / "normalize.wav"
        path.write_bytes(wav(values=(1000, -1000, 500, -500, 0, 0), seconds=.2))
        voice.normalize_loudness(path, -23)
        voice.validate(path, self.recipe)
        with wave.open(str(path), "rb") as audio:
            samples = array("h")
            samples.frombytes(audio.readframes(audio.getnframes()))
        active = [sample for sample in samples if abs(sample) >= 100]
        rms_dbfs = 20 * math.log10(
            math.sqrt(sum(sample * sample for sample in active) / len(active)) / 32767)
        self.assertAlmostEqual(rms_dbfs, -23, delta=.1)
        self.assertLess(max(abs(sample) for sample in samples), 32767)

    def test_approved_source_reused_then_cached(self):
        key = self.pending
        original = self.fixture_approval(key)
        engine = Mock()
        for _ in range(2):
            voice.render(self.data, self.cache, [key], engine)
            self.assertEqual(next(self.cache.glob("*.wav")).read_bytes(), original.read_bytes())
        engine.assert_not_called()

    def test_approval_invalidated_by_settings_and_wav(self):
        key = self.pending
        original = self.fixture_approval(key)
        clip = self.data["clips"][key]
        clip["approval"]["asset_id"] = "123"
        upload = Mock()
        original.write_bytes(wav(values=(1100, -1100)))
        with self.assertRaisesRegex(ValueError, "hash mismatch"):
            voice.render(self.data, self.cache, [key], fake_engine, upload)
        original.unlink()
        with self.assertRaisesRegex(ValueError, "no current recording approval"):
            changed = copy.deepcopy(self.data)
            changed["synthesis"]["speed"] = .7
            voice.render(changed, self.cache, [key], fake_engine, upload)
        self.assertNotIn("123", voice.mapping(changed))
        # The fake renderer can produce valid audio but approval belongs to different bytes.
        with self.assertRaisesRegex(ValueError, "WAV SHA-256"):
            voice.render(self.data, self.cache, [key], lambda r,c,p: p.write_bytes(wav(values=(900, -900))), upload)
        upload.assert_not_called()

    def test_pending_preflight_makes_no_upload(self):
        self.fixture_approval(self.pending)
        upload = Mock()
        with self.assertRaisesRegex(ValueError, "no current recording approval"):
            voice.render(self.data, self.cache, [self.pending, "home"], fake_engine, upload)
        upload.assert_not_called()
        self.assertFalse(list(self.cache.glob("*.wav")))

    def test_process_starts_in_utf8_and_keeps_credentials_out(self):
        adapter = self.cache / "bluetts.py"
        adapter.write_text(
            "import json, os, sys\nfrom pathlib import Path\n"
            "assert sys.flags.utf8_mode and 'GUY_ASSET_KEY' not in os.environ\n"
            "assert 'ROBLOX_API_KEY' not in os.environ\n"
            "assert Path(__file__).read_text().startswith('import')\n"
            "assert json.load(sys.stdin)['phonemes'] == 'bˈet'\n"
            "print('א')\n", encoding="utf8")
        with patch.dict(os.environ, GUY_ASSET_KEY="fake", ROBLOX_API_KEY="fake", PYTHONUTF8="0"), \
             patch.object(voice, "__file__", str(adapter)):
            voice.synthesize(self.recipe, self.data["clips"]["bet"], self.cache / "unused.wav")

    def test_bluetts_rejects_hebrew_vowel_marks_before_synthesis(self):
        output = self.cache / "must-not-exist.wav"
        for phonemes in ("ʔˈalefַ", "bˈet\u05b0", "ʔˈalef🙂", ""):
            with self.subTest(phonemes=phonemes), self.assertRaisesRegex(
                    ValueError, "unsupported characters"):
                bluetts.write_clip({"phonemes": phonemes}, output)
            self.assertFalse(output.exists())

    def test_world_one_sample_phonemes_use_explicit_validated_path(self):
        clips = self.data["clips"]
        world_one = dict.fromkeys(
            clip_id for events in self.data["chapters"].values() for clip_id in events.values())
        for key in world_one:
            with self.subTest(key=key):
                self.assertIn("phonemes", clips[key])
                bluetts.validate_phonemes(clips[key]["phonemes"])
                self.assertEqual(clips[key]["speed"], .85)
                self.assertEqual(clips[key]["loudness_target_dbfs"], -23)
        self.assertEqual(self.recipe["speed"], .65)

    def test_world_one_asr_findings_use_supported_hebrew_phonemes_and_stress(self):
        clips = self.data["clips"]
        for key in ("desert_objective", "camel_rescue", "camel_ability_guide",
                    "sky_transition", "world_complete"):
            with self.subTest(key=key):
                bluetts.validate_phonemes(clips[key]["phonemes"])
                self.assertIn("ɡ", clips[key]["phonemes"])
                self.assertNotIn("gamal", clips[key]["phonemes"])
        lion = clips["lion_ability_guide"]["phonemes"]
        self.assertIn("lenatsˈeax", lion)
        self.assertIn("veliftˈoax", lion)
        self.assertNotIn("ˈoaʔ", lion)
        self.assertIn("laʁˈedet", clips["camel_ability_guide"]["phonemes"])
        self.assertEqual(clips["camel"]["phonemes"], APPROVED["camel"])
        self.assertEqual(clips["gimel"]["phonemes"], APPROVED["gimel"])

    def test_wav_validation(self):
        path = self.cache / "signal.wav"
        path.write_bytes(wav())
        voice.validate(path, self.recipe)
        for invalid in (b"", wav(rate=16000), wav(seconds=.05), wav(values=(0, 0)),
                        wav(values=(1000, 1000)), wav(values=(2, -2)),
                        wav(values=(32767, -32768)), wav()[:-10]):
            with self.subTest(size=len(invalid)), self.assertRaises((ValueError, wave.Error, EOFError)):
                path.write_bytes(invalid)
                voice.validate(path, self.recipe)

    def test_engine_failure_does_not_publish_cache(self):
        for error in (subprocess.TimeoutExpired("mock", 1), subprocess.CalledProcessError(1, "mock")):
            with self.assertRaises(type(error)):
                voice.render(self.data, self.cache, [self.pending], Mock(side_effect=error))
        self.assertFalse(list(self.cache.glob("*.wav")))

    @patch.dict(os.environ, GUY_OWNER="userId:1", GUY_ASSET_KEY="fake")
    @patch("voice_assets.request")
    @patch("voice_assets.verify_target")
    def test_resume_and_deduplicate_by_bytes(self, target, request):
        key = self.pending
        self.fixture_approval(key)
        self.data["clips"]["alias"] = copy.deepcopy(self.data["clips"][key])
        asset = {"assetType": "Audio", "assetId": "123", "moderationResult": {"moderationState": "Approved"}}
        request.side_effect = [{"path": "operations/test"}, {"done": False}, {"done": True, "response": asset}]
        with self.assertRaises(assets.Pending):
            voice.render(self.data, self.cache, [key], upload=assets.uploader())
        route, body, mime = request.call_args_list[0].args
        self.assertEqual(route, "assets")
        self.assertIn(b'"userId": "1"', body)
        self.assertIn(b"RIFF", body)
        self.assertIn("multipart/form-data", mime)
        staged = voice.render(self.data, self.cache, [key, "alias"], upload=assets.uploader())
        self.assertIn('["lion_find"] = "123"', voice.mapping(staged))
        self.assertIn('["alias"] = "123"', voice.mapping(staged))
        self.assertNotIn("asset_id", self.data["clips"][key]["approval"])
        voice.render(staged, self.cache, [key], upload=assets.uploader())
        self.assertEqual(request.call_count, 3)
        voice.catalog(voice.serialize(staged))

    @patch.dict(os.environ, GUY_OWNER="groupId:2", GUY_ASSET_KEY="fake")
    @patch("voice_assets.request", side_effect=TimeoutError)
    @patch("voice_assets.verify_target")
    def test_unknown_post_never_retried(self, target, request):
        self.fixture_approval(self.pending)
        for error in (TimeoutError, RuntimeError):
            with self.assertRaises(error):
                voice.render(self.data, self.cache, [self.pending], upload=assets.uploader())
        request.assert_called_once()

    def test_invalid_mapping_and_moderation_failure(self):
        key = self.pending
        self.fixture_approval(key)
        with self.assertRaisesRegex(ValueError, "Invalid Roblox audio ID"):
            voice.render(self.data, self.cache, [key], upload=lambda k, p, h: "0")
        with patch.dict(os.environ, GUY_OWNER="userId:1", GUY_ASSET_KEY="fake"), \
             patch("voice_assets.verify_target"), \
             patch("voice_assets.request", side_effect=[
                 {"path": "operations/x"}, {"done": True, "response": {"assetType": "Audio", "assetId": "123"}},
                 {"moderationResult": {"moderationState": "Rejected"}}]):
            with self.assertRaisesRegex(RuntimeError, "Rejected"):
                voice.render(self.data, self.cache, [key], upload=assets.uploader())

    @patch("voice_assets.urlopen")
    def test_playtest_target_and_visible_creator_are_checked(self, get):
        def response(data):
            return io.BytesIO(json.dumps(data).encode())

        correct = {"universeId": 10788254967}
        hidden = {"data": [{"id": 0, "creator": {"id": 0, "type": "User"}}]}
        public = {"data": [{"id": 10788254967, "rootPlaceId": 118015300151543,
                            "creator": {"id": 1, "type": "User"}}]}
        get.side_effect = [response(correct), response(hidden)]
        assets.verify_target("userId:1")
        get.side_effect = [response(correct), response(public)]
        assets.verify_target("userId:1")
        get.side_effect = [response(correct), response(public)]
        with self.assertRaisesRegex(RuntimeError, "GUY_OWNER"):
            assets.verify_target("groupId:1")
        get.side_effect = [response({"universeId": 5})]
        with self.assertRaisesRegex(RuntimeError, "do not match"):
            assets.verify_target("userId:1")

    def test_runtime_map_matches_catalog(self):
        self.assertEqual(voice.VOICES.read_text(encoding="utf8"), voice.mapping(self.data))

    @patch("voice_watch.time.sleep", side_effect=InterruptedError)
    @patch("voice_watch.commit", return_value="mock")
    @patch("voice_watch.git")
    def test_watch_only_stages_catalog_and_runtime_map(self, git, commit, sleep):
        git.side_effect = ["abc refs/heads/main", "", "{}", "", ""]
        with self.assertRaises(InterruptedError):
            watcher.watch(lambda raw: ('{"new":true}', "mapping"))
        commit.assert_called_once_with("abc", {"voice.json": '{"new":true}', watcher.TARGET: "mapping"})
        digest = hashlib.sha256(b'{"new":true}').hexdigest()[:10]
        git.assert_called_with("push", watcher.REMOTE, "mock:refs/heads/codex/voice-abc-" + digest)

    @unittest.skipUnless(os.environ.get("GUY_REAL_VOICE") == "1", "requires existing Mosaic models and recordings")
    def test_real_bluetts_and_all_approved_recordings(self):
        original_dir = Path(os.environ["LOCALAPPDATA"]) / "GuyVoice/pronunciation-test"
        for key in APPROVED:
            clip = self.data["clips"][key]
            original = original_dir / clip["approval"]["file"]
            voice.validate(original, self.recipe)
            self.assertEqual(voice.file_hash(original), clip["approval"]["wav_sha256"])
        for key in ("bet", "lion_find"):
            path = self.cache / (key + ".wav")
            voice.synthesize(self.recipe, self.data["clips"][key], path)
            voice.validate(path, self.recipe)

    @patch("builtins.print", Mock())
    @patch("urllib.request.urlopen")
    def test_publish_guard(self, send):
        place = self.cache / "test.rbxl"
        place.write_bytes(b"mock place")
        send.return_value.__enter__.return_value.read.return_value = b'{"versionNumber":1}'
        with patch.object(sys, "argv", ["publish.py", str(place)]), patch.dict(
                os.environ, PLAYTEST_UNIVERSE_ID="10788254967", PLAYTEST_PLACE_ID="118015300151543", ROBLOX_API_KEY="mock"):
            for field in ["PLAYTEST_UNIVERSE_ID", "PLAYTEST_PLACE_ID"]:
                with patch.dict(os.environ, {field: "0"}), self.assertRaises(SystemExit):
                    runpy.run_path("scripts/publish.py", run_name="__main__")
            send.assert_not_called()
            runpy.run_path("scripts/publish.py", run_name="__main__")
            send.assert_called_once()
            self.assertEqual(send.call_args.args[0].data, place.read_bytes())
