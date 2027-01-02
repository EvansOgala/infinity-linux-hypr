#!/usr/bin/env python3

import json
import os
import re
import subprocess
import sys
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen


USER_AGENT = "InfinityLinux-Quickshell/1.0"
MAX_RESPONSE_BYTES = 1_000_000


def read_json(response) -> dict:
    payload = response.read(MAX_RESPONSE_BYTES + 1)
    if len(payload) > MAX_RESPONSE_BYTES:
        raise ValueError("The service response exceeded the configured size limit.")
    return json.loads(payload)


def fetch_json(url: str, headers: dict[str, str] | None = None) -> dict:
    request_headers = {"User-Agent": USER_AGENT, **(headers or {})}
    request = Request(url, headers=request_headers)
    with urlopen(request, timeout=18) as response:
        return read_json(response)


def fetch_weather(city: str) -> dict:
    city = city.strip()
    if not city or len(city) > 100:
        raise ValueError("Enter a city name (up to 100 characters).")

    geocode_url = "https://geocoding-api.open-meteo.com/v1/search?" + urlencode(
        {"name": city, "count": 1, "language": "en", "format": "json"}
    )
    places = fetch_json(geocode_url).get("results") or []
    if not places:
        raise ValueError(f"No location found for {city!r}.")

    place = places[0]
    forecast_url = "https://api.open-meteo.com/v1/forecast?" + urlencode(
        {
            "latitude": place["latitude"],
            "longitude": place["longitude"],
            "current": "temperature_2m,apparent_temperature,weather_code,wind_speed_10m",
            "daily": "weather_code,temperature_2m_max,temperature_2m_min",
            "timezone": "auto",
            "forecast_days": 1,
        }
    )
    data = fetch_json(forecast_url)
    current = data["current"]
    daily = data["daily"]
    return {
        "city": place["name"],
        "country": place.get("country", ""),
        "temperature": current["temperature_2m"],
        "feelsLike": current["apparent_temperature"],
        "weatherCode": current["weather_code"],
        "windSpeed": current["wind_speed_10m"],
        "high": daily["temperature_2m_max"][0],
        "low": daily["temperature_2m_min"][0],
    }


def fetch_crypto() -> dict:
    url = "https://api.coingecko.com/api/v3/simple/price?" + urlencode(
        {"ids": "bitcoin,ethereum,solana", "vs_currencies": "usd"}
    )
    data = fetch_json(url)
    return {
        "items": [
            {"symbol": symbol, "price": data[coin]["usd"]}
            for symbol, coin in (
                ("BTC", "bitcoin"),
                ("ETH", "ethereum"),
                ("SOL", "solana"),
            )
            if coin in data and "usd" in data[coin]
        ]
    }


def search_booru(query: str) -> dict:
    tags = [
        tag for tag in re.split(r"\s+", query.strip())
        if re.fullmatch(r"[A-Za-z0-9_-]{1,64}", tag)
    ]
    if not tags:
        raise ValueError("Enter one or more simple tags to search.")

    url = "https://danbooru.donmai.us/posts.json?" + urlencode(
        {"limit": 12, "tags": "rating:safe " + " ".join(tags)}
    )
    posts = fetch_json(url)
    return {
        "items": [
            {
                "title": post.get("tag_string", "Safe post")[:120],
                "url": f"https://danbooru.donmai.us/posts/{post['id']}",
            }
            for post in posts
            if post.get("id") and post.get("rating") == "s"
        ]
    }


def search_manga(query: str) -> dict:
    query = query.strip()
    if not query or len(query) > 120:
        raise ValueError("Enter a manga title (up to 120 characters).")

    url = "https://api.mangadex.org/manga?" + urlencode(
        {"title": query, "limit": 12}
    )
    data = fetch_json(url)
    items = []
    for manga in data.get("data", []):
        attributes = manga.get("attributes", {})
        title_map = attributes.get("title", {})
        title = title_map.get("en") or next(iter(title_map.values()), "Untitled")
        manga_id = manga.get("id")
        if manga_id:
            items.append(
                {
                    "title": title,
                    "status": attributes.get("status", "unknown"),
                    "url": f"https://mangadex.org/title/{manga_id}",
                }
            )
    return {"items": items}


def ask_chat(model: str, serialized_messages: str) -> dict:
    api_key = os.environ.get("OPENROUTER_API_KEY", "").strip()
    if not api_key:
        raise ValueError(
            "Set OPENROUTER_API_KEY in your session environment or enter it for this session."
        )
    if not re.fullmatch(r"[A-Za-z0-9_.:/-]{1,120}", model):
        raise ValueError("The model name contains unsupported characters.")

    messages = json.loads(serialized_messages)
    if not isinstance(messages, list) or not messages:
        raise ValueError("Send a message before asking the assistant.")

    safe_messages = []
    for message in messages[-12:]:
        if not isinstance(message, dict):
            raise ValueError("Invalid conversation history.")
        role = message.get("role")
        content = message.get("content")
        if role not in {"user", "assistant"} or not isinstance(content, str):
            raise ValueError("Invalid conversation message.")
        if len(content) > 4000:
            raise ValueError("Each chat message must be under 4000 characters.")
        safe_messages.append({"role": role, "content": content})

    payload = json.dumps({"model": model, "messages": safe_messages}).encode()
    request = Request(
        "https://openrouter.ai/api/v1/chat/completions",
        data=payload,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "HTTP-Referer": "https://github.com/EvansOgala/infinity-linux-hypr",
            "X-Title": "Infinity Linux",
            "User-Agent": USER_AGENT,
        },
        method="POST",
    )
    with urlopen(request, timeout=45) as response:
        data = read_json(response)
    choices = data.get("choices") or []
    answer = choices[0].get("message", {}).get("content") if choices else None
    if not isinstance(answer, str) or not answer.strip():
        raise ValueError("The assistant returned an empty response.")
    return {"answer": answer.strip()[:6000]}


def system_stats() -> dict:
    memory = {}
    with open("/proc/meminfo", encoding="utf-8") as info:
        for line in info:
            key, _, value = line.partition(":")
            if key in {"MemTotal", "MemAvailable"}:
                memory[key] = int(value.strip().split()[0])

    total = memory["MemTotal"]
    available = memory["MemAvailable"]
    return {
        "memoryUsedPercent": round((total - available) * 100 / total),
        "memoryUsedGiB": round((total - available) / 1024 / 1024, 1),
        "memoryTotalGiB": round(total / 1024 / 1024, 1),
        "loadAverage": os.getloadavg()[0],
    }


def current_track() -> dict:
    try:
        result = subprocess.run(
            [
                "playerctl",
                "metadata",
                "--format",
                "{{artist}} - {{title}}",
            ],
            capture_output=True,
            check=False,
            text=True,
            timeout=3,
        )
    except subprocess.TimeoutExpired as error:
        raise ValueError("The music player did not respond in time.") from error
    if result.returncode != 0 or not result.stdout.strip():
        raise ValueError("No active music player.")
    return {"track": result.stdout.strip()[:240]}


def dispatch(arguments: list[str]) -> dict:
    if not arguments:
        raise ValueError("Missing feature name.")

    action = arguments[0]
    if action == "weather" and len(arguments) == 2:
        return fetch_weather(arguments[1])
    if action == "crypto" and len(arguments) == 1:
        return fetch_crypto()
    if action == "booru" and len(arguments) == 2:
        return search_booru(arguments[1])
    if action == "manga" and len(arguments) == 2:
        return search_manga(arguments[1])
    if action == "chat" and len(arguments) == 3:
        return ask_chat(arguments[1], arguments[2])
    if action == "system" and len(arguments) == 1:
        return system_stats()
    if action == "media" and len(arguments) == 1:
        return current_track()
    raise ValueError(f"Unsupported feature request: {action}")


def main() -> int:
    try:
        result = dispatch(sys.argv[1:])
    except (HTTPError, URLError, TimeoutError, OSError, ValueError, KeyError) as error:
        result = {"error": str(error)}
        print(json.dumps(result, ensure_ascii=False))
        return 1

    print(json.dumps(result, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
