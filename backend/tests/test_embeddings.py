from types import SimpleNamespace

from digest import embeddings


def test_embed_uses_regional_location(monkeypatch, settings):
    settings.EMBEDDING_LOCATION = "asia-northeast1"
    called = {}

    class FakeModels:
        def embed_content(self, **kwargs):
            return SimpleNamespace(embeddings=[SimpleNamespace(values=[0.1] * 768)])

    def fake_client(location="global"):
        called["location"] = location
        return SimpleNamespace(models=FakeModels())

    monkeypatch.setattr(embeddings, "client", fake_client)

    assert len(embeddings.embed("hello")) == 768
    assert called["location"] == "asia-northeast1"
