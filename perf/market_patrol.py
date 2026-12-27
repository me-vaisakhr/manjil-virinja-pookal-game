"""Transfer only the constable's patrol into the preview with cart rides."""
from pathlib import Path


def change(name, data):
    if name != "market_beat.gd":
        raise ValueError(f"Expected market_beat.gd, got {name!r}")
    source = (Path(__file__).resolve().parents[1] / name).read_bytes()
    # Keep the preview's shift bounds, cart circuit and all lift interactions.
    for start, end in (
        (b"var shift=-1\n", b'var phase="rounds"'),
        (b"  shift=g.day\n", b"  if haul.handled==3:"),
        (b"func _patrol(g,dt):\n", b"func _delivery(g,dt):"),
    ):
        for script in (source, data):
            if script.count(start) != 1 or script.count(end) != 1:
                raise ValueError(f"Unexpected market script near {start!r}")
        block = source[source.index(start):source.index(end)]
        data = data[:data.index(start)] + block + data[data.index(end):]
    return data
