'use strict';

import * as lv from 'lv';
import { display } from 'lvgl.board';
import { W, BODY_Y, BODY_H, HEAD_TOP, HEAD_FONT, HEAD_X, RULE_PAD, SEP_H } from 'lvgl.theme';
import { FONT_REG_15, FONT_REG_20, FONT_SEMI_21, FONT_LIGHT_45 } from 'lvgl.assets';

/*
 * The brightness bar: one control on the page and nothing else, so it takes the
 * full group width and a height a thumb can find without looking.
 */
export const BAR_H	= 48;
export const BAR_RADIUS	= 24;
export const BAR_ICON	= 18;
export const BAR_ICON_X	= 12;
/* The fill never shrinks past the sun, or the icon lands on the dark track and
   disappears. Below that the bar stops being a readout and stays an affordance. */
export const BAR_FILL_MIN = 46;

/* The PIN keypad fills the screen. */
export const PIN_LEN	= 6;
export const PIN_PAD	= 10;
export const PIN_TOP	= 12;
export const PIN_BOTTOM	= 8;
export const PIN_DOT	= 10;
export const PIN_DOT_GAP = 11;
export const PIN_KEY_GAP = 5;

/* Keep room for the longest condition beside the temperature and sky. */
export const WX_SKY = 40;
export const WX_DEG_GAP = 3;
export const WX_DEG_DY = -7;
export const WX_TEMP_X = HEAD_X;
export const WX_SKY_X = W - RULE_PAD - WX_SKY;

const temp_w = lv.text_width(FONT_LIGHT_45, '−88') + WX_DEG_GAP +
	       lv.text_width(FONT_REG_15, '°');
const text_x = WX_TEMP_X + temp_w + HEAD_X;
const stacked = display.orientation == 'portrait' ||
		WX_SKY_X - text_x - HEAD_X < lv.text_width(FONT_REG_20, 'Thunderstorm');

export const WX_TEXT_X = stacked ? HEAD_X : text_x;
export const WX_TEXT_W = (stacked ? W : WX_SKY_X) - HEAD_X - WX_TEXT_X;

/* Centre the current conditions and the forecast in the space below the header. */
const temp_h = lv.font_line_height(FONT_LIGHT_45);
const cond_h = lv.font_line_height(FONT_REG_20);
const text_h = cond_h + lv.font_line_height(FONT_REG_15);
const reading_h = max(temp_h, WX_SKY);
const text_gap = 10;
const current_h = stacked ? reading_h + text_gap + text_h : max(reading_h, text_h);
const icon_h = 18;
const degree_h = lv.font_line_height(FONT_SEMI_21);
const forecast_h = cond_h + icon_h + 2 * degree_h;
const spare = max(0, BODY_H - current_h - forecast_h - SEP_H);
const pad = int(spare / 5);
const top = BODY_Y + pad;

export const WX_TEMP_Y = top + int((reading_h - temp_h) / 2);
export const WX_SKY_Y = top + int((reading_h - WX_SKY) / 2);
export const WX_COND_Y = top + (stacked ? reading_h + text_gap : 0);
export const WX_FEELS_Y = WX_COND_Y + cond_h;
export const WX_RULE_Y = top + current_h + pad;

/* The source provides up to five days. Fit complete columns only. */
const forecast_w = W - RULE_PAD;
const min_col = max(lv.text_width(FONT_REG_20, 'Wed'),
		    lv.text_width(FONT_SEMI_21, '−88°')) + 2;
export const WX_DAYS = max(1, min(5, int(forecast_w / min_col)));
export const WX_COL_W = int(forecast_w / WX_DAYS);
export const WX_COL_X = int((W - WX_DAYS * WX_COL_W) / 2);
export const WX_DAY_Y = WX_RULE_Y + SEP_H + pad;
export const WX_ICON_Y = WX_DAY_Y + cond_h;
export const WX_HI_Y = WX_ICON_Y + icon_h + pad;
export const WX_LO_Y = WX_HI_Y + degree_h;

export const WX_INFO = 17;
export const WX_INFO_Y = HEAD_TOP + int((lv.font_line_height(HEAD_FONT) - WX_INFO) / 2);
export const WX_INFO_GAP = 6;
