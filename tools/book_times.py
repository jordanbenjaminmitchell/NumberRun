"""When each word of a storybook recording starts, so the words can light up -> data/book_times.json. Needs faster-whisper. Usage: python3 tools/book_times.py"""
import json, re
from pathlib import Path
from difflib import SequenceMatcher
import numpy as np, subprocess
from faster_whisper import WhisperModel
root = Path(__file__).resolve().parents[1]; books = json.loads((root / "data/books.json").read_text()); out = {}; guessed = 0
m = WhisperModel("small.en", device="cpu", compute_type="int8", cpu_threads=2)
bare = lambda s: re.sub("[^a-z]", "", s.lower())
def wav(p): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-f", "s16le", "-ac", "1", "-ar", "16000", "-"], capture_output=True).stdout, "<i2").astype("f4") / 32768
for n, b in enumerate(books):
    for i, p in enumerate(b["pages"]):
        rest = p["text"].replace("{k} ", "").split()
        for v, name in (("_liam", ["Liam"]), ("_ezra", ["Ezra"]), ("_friend", ["My friend"]), ("_rest", [])) if "{k}" in p["text"] else (("", []),):
            k = f"bk_{n}_{i}{v}"; a = wav(root / f"voice/{k}.mp3"); want = name + rest; total = len(a) / 16000
            got = [w for s in m.transcribe(a, language="en", word_timestamps=True, beam_size=3, initial_prompt=" ".join(want))[0] for w in s.words]
            # Letters line up even when a word was heard as two, so each word starts where its first letter was heard
            letters, at = "", []
            for w in got:
                t = bare(w.word)
                for j in range(len(t)): at.append(w.start + (w.end - w.start) * j / len(t))
                letters += t
            text = "".join(map(bare, want)); hit = {}
            for x in SequenceMatcher(None, text, letters, autojunk=False).get_matching_blocks():
                for j in range(x.size): hit[x.a + j] = at[x.b + j]
            starts = []; pos = 0
            for w in want: starts.append(hit.get(pos, hit.get(pos + 1))); pos += len(bare(w))
            # Fill the holes by length
            starts[0] = 0.0; guess = np.cumsum([0] + [len(w) + 1.6 for w in want]) / sum(len(w) + 1.6 for w in want) * total
            guessed += sum(x is None for x in starts)
            for j in range(1, len(want)):
                if starts[j] is None: starts[j] = float(guess[j])
                starts[j] = round(min(max(starts[j], starts[j - 1] + .06), total), 2)
            out[k] = starts
(root / "data/book_times.json").write_text(json.dumps(out, separators=(",", ":")))
print(len(out), "recordings,", guessed, "words guessed")
