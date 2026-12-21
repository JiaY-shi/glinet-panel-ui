// SPDX-License-Identifier: GPL-2.0-only
'use strict';

/* Run with the panel service stopped. Exercise the installed pages with
   sample data, including pages normally gated on ubus or UCI settings. */
import * as lv from 'lv';
import * as uloop from 'uloop';

if (!lv.init() || !lv.display_drm(getenv('PANEL_DRM_DEVICE') ?? '/dev/dri/card0', -1))
	die('cannot open the DRM display');

import { display, layout } from 'lvgl.board';
import { W, H, LIST_H } from 'lvgl.theme';
import { FONT_SEMI_21 } from 'lvgl.assets';
import { loader_init } from 'lvgl.loader';
import { runtime_init, settings } from 'lvgl.runtime';
import { sampler_init, state, source_notify } from 'lvgl.sampler';
import { ui_build, ui_seed, view_goto, view_open, view_back, view_pin } from 'lvgl.page';
import { background_load } from 'glinet-panel-ui.lib.background';
import { WX_COL_X, WX_DAYS, WX_COL_W, WX_LO_Y } from 'glinet-panel-ui.lib.theme';

const DIR = '/usr/share/ucode/glinet-panel-ui';
const OUT = ARGV[0] ?? '/tmp';
const MAC = '02:00:00:aa:bb:cc';
const SSID = 'Long wireless network name';

function check(ok, what) {
	if (!ok)
		die(what + '\n');
}

function capture(name) {
	lv.refresh();
	check(lv.screenshot(OUT + '/' + name + '.png'), name);
}

function page(name) {
	let build = loadfile(DIR + '/pages/' + name + '.uc');
	let entry = build();

	entry.name = name;
	return entry;
}

function ports(names) {
	return map(names, name => ({
		name, device: name, up: true, speed: 2500, duplex: 1, rx: 1800400, tx: 245000
	}));
}

check(W == lv.screen().width() && H == lv.screen().height(), 'canvas and DRM differ');
check(WX_COL_X >= 0 && WX_COL_X + WX_COL_W * WX_DAYS <= W, 'forecast width');
check(WX_LO_Y + lv.font_line_height(FONT_SEMI_21) <= LIST_H, 'forecast height');
printf('%dx%d %s, %d days, %s gauges\n', W, H, display.orientation,
       WX_DAYS, layout.gauge.direction);

uloop.init();
runtime_init({ config: 'glinet_panel' });
loader_init({ dir: DIR, config: 'glinet_panel' });
sampler_init([], {
	clock_24: '20:08', clock_12: '8:08', meridiem: 'PM', date: 'Wednesday, 28 September',
	rx: [ 4000, 7500, 9000 ], tx: [ 2000, 1000, 5000 ], bucket: 10000,
	cpu: 49, temp: 58, mem: 61, flash: 22,
	bands: [ 2412, 5180 ], radios: {}, wifi: [],
	networks: [ { ssid: SSID, up: true, security: 'WPA3', clients: 1, key: 'test' } ],
	stations: [ { mac: MAC, ssid: SSID, signal: -53, uptime: 181 } ],
	clients: { [MAC]: { hostname: 'Office laptop', type: 'computer' } },
	iface: { wan: { up: true, uptime: 7390,
			'ipv4-address': [ { address: '192.168.100.201', mask: 24 } ],
			'ipv6-address': [ { address: '2001:db8:1234:5678:9abc:def0:1234:5678', mask: 64 } ] } },
	ports: ports([ 'WAN', 'LAN 1', 'LAN 2', 'LAN 3', 'LAN 4' ])
});

let pages = map([ 'traffic', 'weather', 'wifi', 'wifitoggles', 'radio', 'qrcodes',
		  'clients', 'interfaces', 'ports', 'system', 'brightness', 'reboot' ], page);

for (let name in [ 'touch', 'fonts', 'colours' ]) {
	let entry = page(name);

	entry.test = true;
	push(pages, entry);
}

let background = background_load(settings.background);

ui_build(pages, page('lock'), page('pin'), '123456', background, true, false,
	 { points: 28, card_opa: settings.card_opa });
ui_seed();
capture('lock');

state.weather = {
	text: 'Thunderstorm', temp: -18, feels: -20, glyph: 'storm', day: true,
	days: map([ 'Mon', 'Tue', 'Wed', 'Thu', 'Fri' ], name => ({
		name, hi: 23, lo: -12, glyph: 'cloud'
	}))
};
source_notify('weather', true);
capture('lock-weather');
check(view_pin(), 'missing PIN');
capture('pin');

for (let root in pages) {
	check(view_goto(root.name), root.name);
	capture(root.name);
}

/* Exercise both horizontal panels as well as the five-port fixture. */
for (let names in [
	[ 'WAN', 'LAN' ],
	[ 'WAN', 'LAN 1', 'LAN 2', 'LAN 3', 'LAN 4', 'LAN 5', 'LAN 6', 'LAN 7', 'LAN 8', 'SFP' ]
]) {
	state.ports = ports(names);
	check(view_goto('ports'), 'ports');
	capture('ports-' + length(names));
}

for (let name, params in {
	interface: { name: 'wan' }, client: { mac: MAC }, port: { device: 'WAN' },
	ssid: { ssid: SSID }, qr: { ssid: SSID }
}) {
	check(view_open(name, params), name);
	capture(name);
	check(view_back(), 'back from ' + name);
}
