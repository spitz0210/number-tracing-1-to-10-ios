#!/usr/bin/env python3
"""
Generate lively, sensory-friendly bilingual neural voice packs for NumberTracing (iOS/iPadOS):
- Taiwan Mandarin (zh-TW) for number intros, tracing prompts, counting, practice prompts, stickers, encouragement
- Lively English (en-US) for varied writing & 10-round practice positive praise

Outputs silence-trimmed, loudness-normalized .m4a (AAC, 24kHz mono, 48kbps) clips
into NumberTracing/Resources/Voices/<pack_id>/<pack_id>_<clip_key>.m4a.
"""

import array
import asyncio
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

import av
import edge_tts

REPO_ROOT = Path(__file__).resolve().parent.parent
OUTPUT_ROOT = REPO_ROOT / "NumberTracing" / "Resources" / "Voices"


@dataclass(frozen=True)
class VoicePackConfig:
    pack_id: str
    zh_voice: str
    en_voice: str
    zh_prosody: dict[str, tuple[str, str]]  # mood -> (pitch, rate)
    en_prosody: dict[str, tuple[str, str]]  # mood -> (pitch, rate)


VOICE_PACKS = [
    VoicePackConfig(
        pack_id="hsiaochen",
        zh_voice="zh-TW-HsiaoChenNeural",
        en_voice="en-US-AnaNeural",
        zh_prosody={
            "cheerful": ("+3Hz", "-1%"),
            "warm": ("+2Hz", "-4%"),
            "gentle": ("+0Hz", "-7%"),
        },
        en_prosody={
            "cheerful": ("+0Hz", "+0%"),
            "warm": ("+0Hz", "-3%"),
            "gentle": ("+0Hz", "-5%"),
        },
    ),
    VoicePackConfig(
        pack_id="hsiaoyu",
        zh_voice="zh-TW-HsiaoYuNeural",
        en_voice="en-US-JennyNeural",
        zh_prosody={
            "cheerful": ("+2Hz", "-2%"),
            "warm": ("+0Hz", "-5%"),
            "gentle": ("+0Hz", "-8%"),
        },
        en_prosody={
            "cheerful": ("+2Hz", "-2%"),
            "warm": ("+0Hz", "-4%"),
            "gentle": ("+0Hz", "-6%"),
        },
    ),
]


NUMBERS = [
    (1, "一", "一", "one", "隻", "小熊", "抱抱小熊", "小熊拍拍手稱讚你！"),
    (2, "二", "兩", "two", "顆", "蘋果", "甜美蘋果", "兩顆香甜的蘋果送給你！"),
    (3, "三", "三", "three", "隻", "小兔子", "跳跳小兔", "三隻小兔子開心跳起來！"),
    (4, "四", "四", "four", "台", "小汽車", "彩虹小車", "嘟嘟！四台小汽車出發囉！"),
    (5, "五", "五", "five", "顆", "小星星", "許願星星", "五顆小星星閃閃發亮！"),
    (6, "六", "六", "six", "隻", "小恐龍", "微笑恐龍", "六隻小恐龍一起為你加油！"),
    (7, "七", "七", "seven", "隻", "蝴蝶", "彩虹蝴蝶", "七隻蝴蝶在空中輕輕飛舞！"),
    (8, "八", "八", "eight", "隻", "小魚", "海底小魚", "八隻小魚吐出開心泡泡！"),
    (9, "九", "九", "nine", "顆", "草莓", "草莓蛋糕", "九顆紅通通的大草莓！"),
    (10, "十", "十", "ten", "艘", "太空船", "探索太空船", "十艘太空船一起飛向宇宙！"),
]

EN_TRACING_GENERAL = [
    "Way to go! You are a superstar!",
    "Wonderful writing! I am so proud of you!",
    "Fantastic! High five, little artist!",
    "Bravo! You did an awesome job!",
    "Yay! You are getting better and better!",
    "You nailed it! Keep up the great work!",
]

EN_GRAND_PRAISES = [
    "Hooray! You finished all ten times! You are a writing champion!",
    "Unbelievable! Ten out of ten! High five, superstar!",
    "Awesome job! You practiced ten times! So proud of you!",
    "Bravo! Ten out of ten! What a fantastic writer you are!",
    "Amazing! You did every single one! Way to go!",
]

EN_QUICK_PRAISES = [
    "Nice job!",
    "Awesome!",
    "Great writing!",
    "You rock!",
    "Wonderful!",
    "Fantastic!",
    "Superstar!",
    "Way to go!",
    "Well done!",
    "Amazing!",
]

EN_ROUND_WORDS = [
    "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"
]


def build_clip_manifest() -> list[tuple[str, str, str, str]]:
    """Return list of (clip_key, lang, mood, text)."""
    clips: list[tuple[str, str, str, str]] = [
        ("preview", "zh", "cheerful", "哈囉小朋友！我們一起來寫數字一到十喔！"),
        ("en_preview", "en", "cheerful", "Awesome job! High five, superstar!"),
        ("encourage_1", "zh", "gentle", "沒關係喔，我們再試一次看看！"),
        ("encourage_2", "zh", "gentle", "跟著亮亮的小點點，慢慢畫到終點喔！"),
        ("encourage_3", "zh", "gentle", "加油加油！從發光的小點點開始畫喔！"),
        ("encourage_4", "zh", "gentle", "你做得很好喔，輕輕跟著星星畫畫看！"),
        ("stroke_good_1", "zh", "cheerful", "做得很好！再寫下一筆喔！"),
        ("stroke_good_2", "zh", "cheerful", "好棒喔！接著畫下一筆！"),
        ("en_try_white_paper", "en", "cheerful", "Now try writing it on the white paper!"),
    ]

    for num, digit_word, qty_word, en_word, measure, obj, sticker, sticker_msg in NUMBERS:
        qty_phrase = f"{qty_word}{measure}{obj}"
        clips.extend([
            (f"count_{num}", "zh", "warm", f"{digit_word}！"),
            (f"intro_{num}", "zh", "warm", f"{digit_word}，{qty_phrase}！"),
            (f"trace_{num}", "zh", "warm", f"數字{digit_word}，{qty_phrase}！跟著發光的小點點，慢慢畫到綠色終點喔！"),
            (f"total_{num}", "zh", "cheerful", f"一共有{qty_phrase}喔！"),
            (f"count_total_{num}", "zh", "cheerful", f"{digit_word}！一共有{qty_phrase}喔！"),
            (f"sticker_unlocked_{num}", "zh", "cheerful", f"數字{digit_word}的{sticker}！{sticker_msg}"),
            (f"sticker_locked_{num}", "zh", "gentle", f"寫完數字{digit_word}，就可以拿到{sticker}貼紙喔！"),
            (f"practice_outline_{num}", "zh", "warm", f"練習寫數字{digit_word}！照著底下淡淡的輪廓慢慢寫喔！"),
            (f"practice_freehand_{num}", "zh", "warm", f"練習寫數字{digit_word}！在白紙上自己寫寫看喔！"),
            (f"en_tracing_num_{num}", "en", "cheerful", f"Awesome job! You wrote number {en_word}!"),
        ])

    for i, text in enumerate(EN_TRACING_GENERAL, start=1):
        clips.append((f"en_tracing_gen_{i}", "en", "cheerful", text))

    for i, text in enumerate(EN_GRAND_PRAISES, start=1):
        clips.append((f"en_grand_{i}", "en", "cheerful", text))

    for i, text in enumerate(EN_QUICK_PRAISES, start=1):
        clips.append((f"en_quick_{i}", "en", "cheerful", text))

    for i, word in enumerate(EN_ROUND_WORDS, start=1):
        clips.append((f"en_round_{i}", "en", "cheerful", f"Round {word} complete!"))

    return clips


def trim_normalize_to_m4a(src_mp3: Path, dst_m4a: Path) -> None:
    """Decode MP3, trim leading/trailing silence, normalize peak loudness, encode to M4A (AAC)."""
    target_sr = 24000
    samples = array.array("h")

    with av.open(str(src_mp3)) as container:
        stream = container.streams.audio[0]
        resampler = av.AudioResampler(format="s16", layout="mono", rate=target_sr)
        for frame in container.decode(stream):
            for rframe in resampler.resample(frame):
                samples.frombytes(bytes(rframe.planes[0])[: rframe.samples * 2])
        for rframe in resampler.resample(None):
            samples.frombytes(bytes(rframe.planes[0])[: rframe.samples * 2])

    if not samples:
        raise RuntimeError(f"Decoded empty audio from {src_mp3}")

    threshold = 220
    first_idx = 0
    for i, val in enumerate(samples):
        if abs(val) > threshold:
            first_idx = i
            break

    last_idx = len(samples) - 1
    for i in range(len(samples) - 1, -1, -1):
        if abs(samples[i]) > threshold:
            last_idx = i
            break

    pad_start = int(target_sr * 0.025)
    pad_end = int(target_sr * 0.075)
    start = max(0, first_idx - pad_start)
    end = min(len(samples), last_idx + pad_end)
    trimmed = samples[start:end]

    if len(trimmed) < int(target_sr * 0.12):
        trimmed = samples

    peak = max(abs(x) for x in trimmed) or 1
    target_peak = 26000.0
    gain = min(2.2, target_peak / float(peak))

    fade_samples = min(int(target_sr * 0.012), len(trimmed) // 4)
    n = len(trimmed)
    out_samples = array.array("h", [0] * n)
    for i in range(n):
        env = 1.0
        if fade_samples > 0:
            if i < fade_samples:
                env = i / float(fade_samples)
            elif i >= n - fade_samples:
                env = (n - 1 - i) / float(fade_samples)
        val = int(round(trimmed[i] * gain * env))
        if val > 32767:
            val = 32767
        elif val < -32768:
            val = -32768
        out_samples[i] = val

    dst_m4a.parent.mkdir(parents=True, exist_ok=True)
    tmp_m4a = dst_m4a.with_suffix(".tmp.m4a")
    with av.open(str(tmp_m4a), mode="w", format="ipod") as out_container:
        out_stream = out_container.add_stream("aac", rate=target_sr)
        out_stream.layout = "mono"
        out_stream.bit_rate = 64000

        resampler_out = av.AudioResampler(format="fltp", layout="mono", rate=target_sr)
        chunk_size = 1024
        pts = 0
        raw_bytes = out_samples.tobytes()
        for offset in range(0, len(out_samples), chunk_size):
            count = min(chunk_size, len(out_samples) - offset)
            frame = av.AudioFrame(format="s16", layout="mono", samples=count)
            frame.sample_rate = target_sr
            frame.pts = pts
            pts += count
            chunk = raw_bytes[offset * 2 : (offset + count) * 2]
            plane = frame.planes[0]
            if len(chunk) < plane.buffer_size:
                plane.update(chunk + b"\x00" * (plane.buffer_size - len(chunk)))
            else:
                plane.update(chunk)

            for flt_frame in resampler_out.resample(frame):
                for packet in out_stream.encode(flt_frame):
                    out_container.mux(packet)

        for flt_frame in resampler_out.resample(None):
            for packet in out_stream.encode(flt_frame):
                out_container.mux(packet)
        for packet in out_stream.encode(None):
            out_container.mux(packet)

    tmp_m4a.replace(dst_m4a)


async def synthesize_one(
    sem: asyncio.Semaphore,
    pack: VoicePackConfig,
    clip_key: str,
    lang: str,
    mood: str,
    text: str,
    force: bool = False,
) -> tuple[str, bool]:
    filename = f"{pack.pack_id}_{clip_key}.m4a"
    dst = OUTPUT_ROOT / pack.pack_id / filename
    if not force and dst.exists() and dst.stat().st_size > 1000:
        return (filename, True)

    voice_name = pack.zh_voice if lang == "zh" else pack.en_voice
    pitch, rate = (pack.zh_prosody if lang == "zh" else pack.en_prosody)[mood]
    last_err: Exception | None = None

    for attempt in range(1, 11):
        async with sem:
            try:
                with tempfile.NamedTemporaryFile(suffix=".mp3", delete=False) as tf:
                    tmp_mp3 = Path(tf.name)
                try:
                    comm = edge_tts.Communicate(text, voice_name, rate=rate, pitch=pitch)
                    await asyncio.wait_for(comm.save(str(tmp_mp3)), timeout=15.0)
                    if not tmp_mp3.exists() or tmp_mp3.stat().st_size < 500:
                        raise RuntimeError("Empty mp3 output")
                    trim_normalize_to_m4a(tmp_mp3, dst)
                    await asyncio.sleep(0.08)
                    return (filename, True)
                finally:
                    if tmp_mp3.exists():
                        tmp_mp3.unlink()
            except Exception as exc:
                last_err = exc
        await asyncio.sleep(min(5.0, 0.7 * attempt))

    print(f"FAILED {filename}: {last_err}", file=sys.stderr)
    return (filename, False)


async def main() -> int:
    force = "--force" in sys.argv
    selected_packs = [arg for arg in sys.argv[1:] if not arg.startswith("--")]
    packs = [p for p in VOICE_PACKS if not selected_packs or p.pack_id in selected_packs]

    manifest = build_clip_manifest()
    total = len(packs) * len(manifest)
    print(f"Generating {total} bilingual voice clips across {len(packs)} packs...")

    sem = asyncio.Semaphore(4)
    tasks = [
        synthesize_one(sem, pack, key, lang, mood, text, force=force)
        for pack in packs
        for key, lang, mood, text in manifest
    ]

    done = 0
    failed = []
    for coro in asyncio.as_completed(tasks):
        fname, ok = await coro
        done += 1
        if not ok:
            failed.append(fname)
        if done % 30 == 0 or done == total:
            print(f"Progress: {done}/{total} (failed: {len(failed)})", flush=True)

    if failed:
        print("Failed clips:", failed, file=sys.stderr)
        return 1

    total_bytes = sum(p.stat().st_size for p in OUTPUT_ROOT.rglob("*.m4a"))
    print(f"Done! {total} clips ready, total size: {total_bytes / (1024 * 1024):.2f} MB")
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
