# glinet-panel-ui

The touchscreen interface for GL.iNet routers with a DRM display, including
the BE10000 and BE14000 (320×240 landscape) and GL-VB7200BE (172×320 portrait).

It shows an idle clock with the weather and the link rate, then a set of pages
the user swipes between: traffic, wireless, the networks and their switches, the
radios, QR codes to join them, the clients, the interfaces and their addresses,
the ports, the system gauges, brightness and reboot. Rows open sub pages with
the detail behind them.

## Display layout

The OpenWrt package maps each supported board to a display profile in
`/etc/board-panel.json`. The splash and service start only for listed boards.
The application uses `lvgl.board` from
[ucode-mod-lvgl](https://github.com/blogic/ucode-mod-lvgl) to load the profile.

```json
{
  "boards": {
    "glinet,gl-be10000": "320x240",
    "glinet,gl-vb7200be": "gl-vb7200be"
  },
  "profiles": {
    "320x240": {
      "display": { "width": 320, "height": 240, "orientation": "landscape" },
      "backgrounds": { "7": "bg-2-horiz-lines" }
    },
    "gl-vb7200be": {
      "display": { "width": 172, "height": 320, "orientation": "portrait" }
    }
  }
}
```

The orientation defaults to the aspect ratio. The UI fits the clock,
weather forecast, ports and charts to the available space. Shared widget
overrides belong in the profile's `layout` object. The splash draws on the
active DRM screen. The Ports page still reads the network configuration
from OpenWrt's `/etc/board.json`.

The optional `backgrounds` map overrides individual numbers from
`/etc/config/glinet_panel`. Use the filename in
`/usr/share/glinet-panel-ui/backgrounds/` without the `.png` extension.
The GL-BE10000 profile above uses `bg-2-horiz-lines.png` for background
`7`. To use a custom image, place a PNG with the panel's native dimensions
in that directory and name it in the profile. Unlisted numbers keep their
standard images. Set the number to `0` for a black background. A missing
or incorrectly sized image also leaves it black.

With the service stopped and the packages installed, run
`ucode test/render.uc /tmp` to render the pages with sample data and save
PNG snapshots using the configured background and list opacity. The test
checks the logical dimensions against the screen and verifies that the
forecast fits on it.

## Screens

Every picture below is the panel itself at 320x240, taken with
ubus call lvgl screenshot.

<table>
<tr>
<td align="center"><img src="screenshots/idle.png" width="240"><br><sub>Idle</sub></td>
<td align="center"><img src="screenshots/pin.png" width="240"><br><sub>PIN</sub></td>
<td align="center"><img src="screenshots/traffic.png" width="240"><br><sub>Traffic</sub></td>
</tr>
<tr>
<td align="center"><img src="screenshots/weather.png" width="240"><br><sub>Weather</sub></td>
<td align="center"><img src="screenshots/wifi.png" width="240"><br><sub>Wi-Fi</sub></td>
<td align="center"><img src="screenshots/wifi-ssid.png" width="240"><br><sub>Wi-Fi, one network</sub></td>
</tr>
<tr>
<td align="center"><img src="screenshots/qrcodes.png" width="240"><br><sub>QR codes</sub></td>
<td align="center"><img src="screenshots/ports.png" width="240"><br><sub>Ports</sub></td>
<td align="center"><img src="screenshots/system.png" width="240"><br><sub>System</sub></td>
</tr>
</table>

## Packaging

The OpenWrt package is glinet-panel-ui in
[feed-blogic](https://github.com/blogic/feed-blogic).

## Licence

The application is GPL-2.0-only; LICENSE.txt carries the text.
