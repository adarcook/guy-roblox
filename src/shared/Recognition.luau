local Recognition = {}

function Recognition.issue(session, id)
    session.challengeSequence = (session.challengeSequence or 0) + 1
    session.challenge, session.challengeToken = id, session.challengeSequence
    return session.challengeToken
end

function Recognition.clear(session)
    session.challengeSequence = (session.challengeSequence or 0) + 1
    session.challenge, session.challengeToken = nil, session.challengeSequence
    return session.challengeToken
end

function Recognition.matches(session, id, token)
    return type(id) == "string" and session.challenge == id
        and type(token) == "number" and token == session.challengeToken
end

return Recognition
