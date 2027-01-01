"""Stand-ins for the sounds that are not in git: noise as long as each (names and bytes of sounds.lst)."""
import os, sys, wave
for l in open(sys.argv[1]):
    n, b = l.split()
    with wave.open(os.path.join(sys.argv[2], n), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(os.urandom(int(b) // 4 * 4))
