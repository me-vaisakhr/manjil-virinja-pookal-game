Monsoon 11   •   Body contact sampling
With Godot 4.7.2, Python 3 and clang++ installed, run
bash exact.sh open 90
bash exact.sh moving 90 taxi saloon lorry matador
The first command exercises the entry and exit paths through open doorways for eight distinct road vehicles. The second includes door swing and hand contact on the six with hinged doors. The two autos have open entries.
Each path is sampled at 91 points per direction. Triangle crossings are measured between the selected parts of the body and vehicle surfaces. Hands on rails and handles, feet at floor level and contact with cushions can register. Contacts still occur at those surfaces and occasional clipping remains. Re-run python3 report.py exactopen.csv 1 for exit samples. The tests do not cover garments, every slope, other forms of transport or every possible posture. Older files one level up are earlier development snapshots.
