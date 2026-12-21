'use strict';

import { display } from 'lvgl.board';
import * as lv from 'lv';
import { C_TXT, C_TXT_DIM, C_SKY, W, H, TRACK_SPACE } from 'lvgl.theme';
import { WX_SKY } from '../lib/theme.uc';
import { text_new, text_set, icon_new } from 'lvgl.widget';
import { sky_image, degrees_unit } from '../lib/weather.uc';
import { rate_fmt } from 'lvgl.rate';
import { centre, chain_at } from 'lvgl.layout';
import { FONT_REG_15, FONT_REG_20, FONT_REG_26, FONT_THIN_112,
	 FONT_LIGHT_45 } from 'lvgl.assets';
import { IMAGE_WX_CLOUD_LG } from '../lib/assets.uc';

/* Fixed cells placed outward from a pinned dot, so no reading can move
   another. Never a flow. */
const RATE_GAP_X = 6;
const RATE_VAL_W = 44;
const RATE_UNIT_W = 31;
const RATE_ARROW_W = 17;
const RATE_DOT_W = 6;

const RATE_CELLS = [ RATE_ARROW_W, RATE_UNIT_W, RATE_VAL_W ];

const RATE_DOT_X = centre(W, RATE_DOT_W);
const RATE_L_AT = chain_at(RATE_DOT_X, RATE_CELLS, RATE_GAP_X, -1);
const RATE_R_AT = chain_at(RATE_DOT_X + RATE_DOT_W, RATE_CELLS, RATE_GAP_X, 1);

const DATE_H = lv.font_line_height(FONT_REG_20);
const MER_H = lv.font_line_height(FONT_REG_15);
const RATE_H = lv.font_line_height(FONT_REG_20);
const RATE_STACK = RATE_L_AT[-1] < 0;
const RATE_ROW_GAP = 5;
const RATES_H = RATE_STACK ? RATE_H * 2 + RATE_ROW_GAP : RATE_H;

const WX_GAP = 10;
const WX_COL_W = min(108, W - WX_GAP - WX_SKY);
const WX_COND_H = lv.font_line_height(FONT_REG_15);
const WX_TEMP_H = lv.font_line_height(FONT_REG_26);
const WX_STACK = 2;
const WX_BLOCK_H = WX_COND_H + WX_STACK + WX_TEMP_H;
const WX_BLOCK_W = WX_COL_W + WX_GAP + WX_SKY;

const SMALL_H = lv.font_line_height(FONT_LIGHT_45);
const SMALL_MER_GAP = 2;
const SMALL_W = W - WX_BLOCK_W - 14 - 8;
const STACKED = display.orientation == 'portrait' ||
		lv.text_width(FONT_LIGHT_45, '00:00', TRACK_SPACE) > SMALL_W;
const CLOCK_FONT = lv.text_width(FONT_THIN_112, '00:00', TRACK_SPACE) <= W
	? FONT_THIN_112 : FONT_LIGHT_45;
const CLOCK_H = lv.font_line_height(CLOCK_FONT);

const WX_COL_X = STACKED ? centre(W, WX_BLOCK_W) : W - 14 - WX_BLOCK_W;
const WX_SKY_X = WX_COL_X + WX_COL_W + WX_GAP;

let date, clock_big, clock_small, meridiem;
let wx_cond, wx_temp, wx_sky;
let down_val, down_unit, up_val, up_unit;
let state, clock_24h, wx_shown, sky_shown;
let clock_y;
let rates = [];

function rate_cell(parent, x, w, align, text) {
	let cell = text_new(parent, FONT_REG_20, C_TXT_DIM, text);

	cell.obj.set({ x, w });
	cell.obj.style({ text_align: align });

	push(rates, cell.obj);

	return cell;
}

function clock_text() {
	return clock_24h ? state.clock_24 : state.clock_12;
}

function clock_place() {
	let compact = wx_shown && !STACKED;
	let clock = compact ? clock_small : clock_big;
	let font = compact ? FONT_LIGHT_45 : CLOCK_FONT;
	let width = compact ? SMALL_W : W;

	clock.obj.set({ x: centre(width, lv.text_width(font, clock_text(), TRACK_SPACE)),
			y: clock_y });
}

function layout_set(weather) {
	if (wx_shown === weather)
		return;

	wx_shown = weather;

	let compact = weather && !STACKED;
	let weather_h = weather && STACKED ? WX_BLOCK_H : 0;
	let mer_h = clock_24h || compact ? 0 : MER_H;
	let free = H - DATE_H - CLOCK_H - mer_h - weather_h - RATES_H;
	let gap = max(0, min(32, int(free / (weather_h ? 5 : 4))));
	let top = centre(H, H - free + gap * (weather_h ? 3 : 2));
	let middle = top + DATE_H + gap;
	let weather_y = STACKED ? middle + CLOCK_H + mer_h + gap
				: middle + centre(CLOCK_H, WX_BLOCK_H);
	let rate_y = middle + CLOCK_H + mer_h + gap + (weather_h ? weather_h + gap : 0);

	date.obj.set({ y: top });
	clock_big.obj.hidden(compact);
	clock_small.obj.hidden(!compact);
	clock_y = compact ? middle + centre(CLOCK_H, SMALL_H +
			  (clock_24h ? 0 : SMALL_MER_GAP + MER_H)) : middle;
	meridiem.obj.set({ x: 0, w: compact ? SMALL_W : W,
			   y: compact ? clock_y + SMALL_H + SMALL_MER_GAP : middle + CLOCK_H });

	wx_cond.obj.hidden(!weather);
	wx_temp.obj.hidden(!weather);
	wx_sky.hidden(!weather);
	wx_cond.obj.set({ y: weather_y });
	wx_temp.obj.set({ y: weather_y + WX_COND_H + WX_STACK });
	wx_sky.set({ y: weather_y + centre(WX_BLOCK_H, WX_SKY) });

	for (let row in rates)
		row.set({ y: rate_y });

	if (RATE_STACK)
		up_val.obj.set({ y: rate_y + RATE_H + RATE_ROW_GAP });

	clock_place();
}

function weather_update() {
	let wx = state.weather;

	layout_set(wx != null);

	if (!wx)
		return;

	text_set(wx_cond, wx.text);
	text_set(wx_temp, degrees_unit(wx.temp));

	let sky = sky_image(wx.glyph, wx.day);

	/* Guarded like a reading: an image source is set rather than compared, and
	   this runs every second while the sky changes hourly. */
	if (sky_shown == sky)
		return;

	sky_shown = sky;
	wx_sky.src(sky);
}

function page_build(parent, ctx) {
	state = ctx.state;
	clock_24h = ctx.clock_24h;

	date = text_new(parent, FONT_REG_20, C_TXT_DIM, '');
	date.obj.set({ x: 0, w: W });
	date.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });

	clock_big = text_new(parent, CLOCK_FONT, C_TXT, '');
	clock_big.obj.style({ text_letter_space: TRACK_SPACE });

	clock_small = text_new(parent, FONT_LIGHT_45, C_TXT, '');
	clock_small.obj.style({ text_letter_space: TRACK_SPACE });
	clock_small.obj.hidden(true);

	wx_cond = text_new(parent, FONT_REG_15, C_TXT_DIM, '');
	wx_cond.obj.set({ x: WX_COL_X, w: WX_COL_W, h: WX_COND_H });
	wx_cond.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	wx_cond.obj.long_mode(lv.LABEL_LONG_DOTS);
	wx_cond.obj.hidden(true);

	wx_temp = text_new(parent, FONT_REG_26, C_TXT, '');
	wx_temp.obj.set({ x: WX_COL_X, w: WX_COL_W });
	wx_temp.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	wx_temp.obj.hidden(true);

	wx_sky = icon_new(parent, IMAGE_WX_CLOUD_LG, C_SKY);
	wx_sky.set({ x: WX_SKY_X });
	wx_sky.hidden(true);

	meridiem = text_new(parent, FONT_REG_15, C_TXT_DIM, '');
	meridiem.obj.style({ text_align: lv.TEXT_ALIGN_CENTER });
	meridiem.obj.hidden(clock_24h);

	if (RATE_STACK) {
		down_val = rate_cell(parent, 0, W, lv.TEXT_ALIGN_CENTER, '');
		up_val = rate_cell(parent, 0, W, lv.TEXT_ALIGN_CENTER, '');

		return;
	}

	rate_cell(parent, RATE_DOT_X, RATE_DOT_W, lv.TEXT_ALIGN_CENTER, '·');

	rate_cell(parent, RATE_L_AT[0], RATE_ARROW_W, lv.TEXT_ALIGN_CENTER, '↓');
	down_unit = rate_cell(parent, RATE_L_AT[1], RATE_UNIT_W,
			      lv.TEXT_ALIGN_CENTER, '');
	down_val = rate_cell(parent, RATE_L_AT[2], RATE_VAL_W,
			     lv.TEXT_ALIGN_RIGHT, '');

	rate_cell(parent, RATE_R_AT[0], RATE_ARROW_W, lv.TEXT_ALIGN_CENTER, '↑');
	up_unit = rate_cell(parent, RATE_R_AT[1], RATE_UNIT_W,
			    lv.TEXT_ALIGN_CENTER, '');
	up_val = rate_cell(parent, RATE_R_AT[2], RATE_VAL_W,
			   lv.TEXT_ALIGN_LEFT, '');
}

function page_update(source) {
	let now = clock_text();
	let moved = clock_big.last != now;
	let date_text = state.date;

	if (lv.text_width(FONT_REG_20, date_text) > W) {
		let calendar = localtime(time());

		date_text = sprintf('%d/%02d', calendar.mday, calendar.mon);
	}

	text_set(date, date_text);
	text_set(clock_big, now);
	text_set(clock_small, now);

	if (!clock_24h)
		text_set(meridiem, state.meridiem);

	weather_update();

	if (moved)
		clock_place();

	let down = rate_fmt(state.rx[-1] ?? 0);
	let up = rate_fmt(state.tx[-1] ?? 0);

	if (RATE_STACK) {
		text_set(down_val, sprintf('↓ %s %s', down.value, down.unit));
		text_set(up_val, sprintf('↑ %s %s', up.value, up.unit));

		return;
	}

	text_set(down_val, down.value);
	text_set(down_unit, down.unit);
	text_set(up_val, up.value);
	text_set(up_unit, up.unit);
}

return {
	needs: [ 'clock', 'wan', 'weather' ],
	build: page_build,
	enter: page_update,
	update: page_update
};
