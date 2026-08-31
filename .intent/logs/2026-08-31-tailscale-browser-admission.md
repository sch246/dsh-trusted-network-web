# Tailscale browser admission evidence

The upstream browser-token change made nginx-proxied requests return 401 even though this host already admits the site through Tailscale. `/etc/nginx/conf.d/dsh.conf` terminates `dsh.sch246.top`, rewrites the upstream Host to `127.0.0.1:3082`, clears Origin, and proxies to the loopback-only service. UFW defaults incoming traffic to deny and allows this service through `tailscale0`; `dsh.sch246.top` resolves to `10.12.23.2`.

The selected realization adds an explicit Connection authentication mode. `browser-cookie` remains the product default. `none` skips only launch-token and cookie admission, while the shared request rejection seam still executes Host, Origin, and Fetch Metadata checks for both HTTP API and WebSocket traffic.
