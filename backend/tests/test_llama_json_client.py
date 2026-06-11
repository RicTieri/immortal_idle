from __future__ import annotations

import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from llama_json_client import LlamaJsonClient, LlamaJsonError, parse_json_payload


class _Response:
    def __init__(self, raw: str) -> None:
        self.raw = raw

    def raise_for_status(self) -> None:
        return None

    def json(self) -> dict[str, str]:
        return {"response": self.raw}


class LlamaJsonClientTest(unittest.TestCase):
    def test_parse_valid_json(self) -> None:
        self.assertEqual(parse_json_payload('{"ok": true}'), {"ok": True})

    def test_parse_invalid_json(self) -> None:
        with self.assertRaises(ValueError):
            parse_json_payload("nessun json")

    def test_retry_after_invalid_json(self) -> None:
        calls = iter([_Response("non json"), _Response('{"ok": true}')])

        def post(*args, **kwargs):
            return next(calls)

        client = LlamaJsonClient(post_func=post)
        self.assertEqual(client.generate_json("prompt"), {"ok": True})

    def test_retry_failure(self) -> None:
        def post(*args, **kwargs):
            return _Response("non json")

        client = LlamaJsonClient(post_func=post)
        with self.assertRaises(LlamaJsonError):
            client.generate_json("prompt", attempts=2)


if __name__ == "__main__":
    unittest.main()
