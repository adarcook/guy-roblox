import json
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch
import wave

sys.path.insert(0, str(Path("scripts").resolve()))
import bluetts
import voice
import voice_assets as assets
import voice_watch as watcher


def fake_engine(text, path):
    with wave.open(str(path), "wb") as audio:
        audio.setparams((1, 2, 16000, 0, "NONE", ""))
        audio.writeframes(b"\x01\x00" * 800)


class VoiceTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.cache = Path(temp.name)
        self.lines = voice.catalog(Path("voice.json").read_bytes())
        self.one = {"lion_find": self.lines["lion_find"]}

    def test_catalog(self):
        for raw in ['{"a":"א","a":"ב"}', '{"../x":"א"}', '{"a":""}', '{"x":"$()"}']:
            with self.assertRaises(ValueError):
                voice.catalog(raw)
        self.assertEqual(voice.mapping({"lion_find": "123"}), 'return {\n    ["lion_find"] = "123",\n}\n')

    def test_incremental(self):
        engine = Mock(side_effect=fake_engine)
        for lines, count in [(self.one, 1), (self.one, 1), (dict(self.one, extra="חדש"), 2),
                             (dict(self.one, extra="שונה"), 3), (dict(self.one, alias=self.one["lion_find"]), 3)]:
            voice.render(lines, self.cache, engine)
            self.assertEqual(engine.call_count, count)

    def test_process_contract(self):
        adapter = self.cache / "mock.py"
        adapter.write_text("import sys, wave\nfrom pathlib import Path\n"
                           "assert 'GUY_ASSET_KEY' not in sys.argv and 'GUY_ASSET_KEY' not in __import__('os').environ\n"
                           f"assert sys.stdin.buffer.read().decode() == {self.one['lion_find']!r}\n"
                           "with wave.open(sys.argv[1], 'wb') as w:\n"
                           "    w.setparams((1,2,16000,0,'NONE',''))\n    w.writeframes(bytes(100))", encoding="utf8")
        adapter.rename(self.cache / "bluetts.py")
        with patch.dict(os.environ, GUY_ASSET_KEY="fake"), patch.object(voice, "__file__", str(adapter)):
            voice.render(self.one, self.cache)

    def test_mosaic_adapter(self):
        blue, hub, sf = Mock(), Mock(), Mock()
        blue.BlueTTS.return_value.synthesize.return_value = ([0], 44100)
        with patch.dict(sys.modules, blue_onnx=blue, huggingface_hub=hub, soundfile=sf), \
             patch.dict(os.environ, GUY_BLUE_DIR=str(self.cache)):
            bluetts.write_clip("שלום", "test.wav")
        blue.BlueTTS.return_value.synthesize.assert_called_once_with("שלום", lang="he")
        sf.write.assert_called_once_with("test.wav", [0], 44100, subtype="PCM_16")
        self.assertTrue(hub.hf_hub_download.call_args.kwargs["local_files_only"])

    def test_engine_failure(self):
        upload = Mock()
        for error in [subprocess.TimeoutExpired("mock", 1), subprocess.CalledProcessError(1, "mock")]:
            with self.assertRaises(type(error)):
                voice.render(self.one, self.cache, Mock(side_effect=error), upload)
        with self.assertRaises((wave.Error, EOFError)):
            voice.render(self.one, self.cache, lambda t, p: p.write_bytes(b"bad"), upload)
        upload.assert_not_called()
        self.assertFalse(list(self.cache.glob("*.wav")))

    @patch.dict(os.environ, GUY_OWNER="userId:1", GUY_ASSET_KEY="fake")
    @patch("voice_assets.request")
    def test_resume_and_reuse(self, request):
        asset = {"assetType": "Audio", "assetId": "123", "moderationResult": {"moderationState": "Approved"}}
        request.side_effect = [{"path": "operations/test"}, {"done": False}, {"done": True, "response": asset}]
        with self.assertRaises(assets.Pending):
            voice.render(self.one, self.cache, fake_engine, assets.uploader())
        route, body, mime = request.call_args_list[0].args
        self.assertEqual(route, "assets")
        self.assertIn(b'"userId": "1"', body)
        self.assertIn(b"RIFF", body)
        self.assertIn("multipart/form-data", mime)
        for _ in range(2):
            self.assertEqual(voice.render(self.one, self.cache, fake_engine, assets.uploader()), {"lion_find": "123"})
        self.assertEqual(request.call_count, 3)

    @patch.dict(os.environ, GUY_OWNER="groupId:2", GUY_ASSET_KEY="fake")
    @patch("voice_assets.request", side_effect=TimeoutError)
    def test_unknown_post_never_retried(self, request):
        for error in [TimeoutError, RuntimeError]:
            with self.assertRaises(error):
                voice.render(self.one, self.cache, fake_engine, assets.uploader())
        request.assert_called_once()

    def test_rejected_or_invalid(self):
        with self.assertRaises(ValueError):
            voice.render(self.one, self.cache, fake_engine, lambda k, p: "0")
        with patch.dict(os.environ, GUY_OWNER="userId:1", GUY_ASSET_KEY="fake"), \
             patch("voice_assets.request", side_effect=[
                 {"path": "operations/x"}, {"done": True, "response": {"assetType": "Audio", "assetId": "123"}},
                 {"moderationResult": {"moderationState": "Rejected"}}]):
            with self.assertRaises(RuntimeError):
                voice.render(self.one, self.cache, fake_engine, assets.uploader())

    @patch("voice_watch.time.sleep", side_effect=InterruptedError)
    @patch("voice_watch.commit", return_value="mock")
    @patch("voice_watch.git")
    def test_watch_branch_only(self, git, commit, sleep):
        git.side_effect = ["abc refs/heads/main", "", "{}", "return {}", "", ""]
        with self.assertRaises(InterruptedError):
            watcher.watch(lambda raw: "mapping")
        git.assert_called_with("push", watcher.REMOTE, "mock:refs/heads/codex/voice-abc")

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
                    runpy.run_path("scripts/publish.py")
            send.assert_not_called()
            runpy.run_path("scripts/publish.py")
            send.assert_called_once()
            self.assertEqual(send.call_args.args[0].data, place.read_bytes())
