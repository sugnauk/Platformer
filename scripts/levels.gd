class_name Levels
## Level data. Rects are [x, y, w, h] with (x, y) the top-left corner, in px.
## y grows downward. Player is 12x22; max jump is ~70px high, ~130px far.

const LEVELS := [
	{
		"name": "Test Room: Leapfrog",
		"spawn": Vector2(60, 388),
		"kill_y": 700.0,
		"always": [[-200, 400, 460, 60], [1250, 230, 220, 40]],
		"lit": [
			[320, 380, 80, 16],   # A: reached by carrying the lantern
			[460, 340, 80, 16],   # B
			[600, 300, 80, 16],   # C
			[870, 260, 80, 16],   # D: gap too wide to jump; throw + swap
		],
		"moving": [
			# [x, y, w, h, dx, dy]
			[1040, 300, 80, 16, 0, -90],
		],
		"spikes": [],
		"goal": [1390, 182, 28, 48],
	},
]
