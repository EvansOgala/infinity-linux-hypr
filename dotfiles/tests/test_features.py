import io
import json
import os
import sys
import unittest
from pathlib import Path
from unittest.mock import patch
from urllib.parse import parse_qs, urlparse


SCRIPT_DIR = (
    Path(__file__).resolve().parents[1]
    / ".config"
    / "quickshell"
    / "infinity"
    / "scripts"
)
sys.path.insert(0, str(SCRIPT_DIR))

import features


class FeatureTests(unittest.TestCase):
    def test_weather_uses_geocoding_then_forecast(self):
        with patch.object(
            features,
            "fetch_json",
            side_effect=[
                {"results": [{"name": "Oslo", "country": "Norway", "latitude": 59.9, "longitude": 10.7}]},
                {
                    "current": {
                        "temperature_2m": 8,
                        "apparent_temperature": 6,
                        "weather_code": 2,
                        "wind_speed_10m": 10,
                    },
                    "daily": {
                        "temperature_2m_max": [10],
                        "temperature_2m_min": [3],
                    },
                },
            ],
        ) as fetch:
            result = features.fetch_weather("Oslo")

        self.assertEqual(result["city"], "Oslo")
        self.assertEqual(result["temperature"], 8)
        self.assertEqual(fetch.call_count, 2)
        self.assertIn("forecast", fetch.call_args.args[0])

    def test_booru_returns_only_safe_text_links(self):
        posts = [
            {"id": 4, "rating": "s", "tag_string": "landscape sunset", "file_url": "https://image.invalid/a.jpg"},
            {"id": 5, "rating": "e", "tag_string": "unsafe", "file_url": "https://image.invalid/b.jpg"},
        ]
        with patch.object(features, "fetch_json", return_value=posts) as fetch:
            result = features.search_booru("landscape sunset")

        self.assertEqual(
            result["items"],
            [{
                "title": "landscape sunset",
                "url": "https://danbooru.donmai.us/posts/4",
            }],
        )
        query = parse_qs(urlparse(fetch.call_args.args[0]).query)
        self.assertIn("rating:safe", query["tags"][0])

    def test_chat_requires_key_without_network_access(self):
        with patch.dict(os.environ, {"OPENROUTER_API_KEY": ""}), patch.object(
            features, "urlopen"
        ) as open_url:
            with self.assertRaisesRegex(ValueError, "OPENROUTER_API_KEY"):
                features.ask_chat("openai/gpt-4o-mini", '[{"role":"user","content":"hi"}]')
        open_url.assert_not_called()

    def test_chat_keeps_key_out_of_request_body(self):
        api_response = io.BytesIO(
            json.dumps({"choices": [{"message": {"content": "Hello"}}]}).encode()
        )
        with patch.dict(os.environ, {"OPENROUTER_API_KEY": "test-only-key"}), patch.object(
            features, "urlopen", return_value=api_response
        ) as open_url:
            result = features.ask_chat(
                "openai/gpt-4o-mini",
                '[{"role":"user","content":"hi"}]',
            )

        request = open_url.call_args.args[0]
        self.assertEqual(request.get_header("Authorization"), "Bearer test-only-key")
        self.assertNotIn(b"test-only-key", request.data)
        self.assertEqual(result, {"answer": "Hello"})

    def test_response_size_is_bounded(self):
        with patch.object(features, "MAX_RESPONSE_BYTES", 2):
            with self.assertRaisesRegex(ValueError, "configured size limit"):
                features.read_json(io.BytesIO(b'{"ok":true}'))


if __name__ == "__main__":
    unittest.main()
