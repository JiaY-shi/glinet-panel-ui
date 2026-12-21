// SPDX-License-Identifier: GPL-2.0-only
'use strict';

import * as lv from 'lv';
import * as board from 'lvgl.board';
import { W, H } from 'lvgl.theme';

const BG_DIR = '/usr/share/glinet-panel-ui/backgrounds';

const BACKGROUNDS = [
	'bg-1-vert-lines',
	'bg-2-horiz-lines',
	'bg-3-vert-waves',
	'bg-4-horiz-waves',
	'bg-5-diag-steep',
	'bg-6-diag-shallow',
	'bg-7-diag-waves-steep',
	'bg-8-diag-waves-shallow'
];

const backgrounds = board.profile?.backgrounds;

export function background_load(which) {
	if (type(which) != 'int' || which < 1 || which > length(BACKGROUNDS))
		return null;

	let name = type(backgrounds) == 'object' ? backgrounds[which] : null;

	/* Profile entries name installed PNGs without a path or extension. */
	if (type(name) != 'string' || !match(name, /^[a-zA-Z0-9_-]+$/))
		name = BACKGROUNDS[which - 1];

	let path = sprintf('%s/%s.png', BG_DIR, name);
	let index = lv.image_load(path);

	if (index == null) {
		warn(sprintf('panel: background %s could not be loaded\n', path));
		return null;
	}

	/* The panel draws backgrounds at their native size. */
	let image = lv.image(lv.screen());

	image.src(index);
	let fits = image.width() == W && image.height() == H;

	image.delete();
	return fits ? index : null;
};
