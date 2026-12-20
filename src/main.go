// Command gateway connects qBittorrent's Web UI to the FygoOS desktop. It is
// the gateway-fygoos proxy with -strip-prefix and -theme (qBittorrent has no
// base URL setting; its auto color scheme uses matchMedia), plus fygoos.js,
// which lets the Web UI run in a FygoOS window.
//
// The Web UI loads views/*.html into its page. Those are HTML fragments with
// inline scripts: the proxy adds no scripts to them, since rss.html has a
// "<head>" inside a JavaScript string and would break.
package main

import (
	"context"
	_ "embed"
	"flag"
	"log"
	"net/http"
	"strings"

	gateway "github.com/ValentinDoche/gateway-fygoos"
)

//go:embed fygoos.js
var fygoosJS string

func main() {
	var (
		socket   = flag.String("socket", "app.sock", "Unix socket for the FygoOS gateway")
		settings = flag.String("settings", "settings", "settings file (port_access=, port=)")
		target   = flag.String("target", "127.0.0.1:48080", "qBittorrent Web UI address")
		prefix   = flag.String("prefix", "/app/qbittorrent-nox", "gateway prefix")
		message  = flag.String("unavailable", "", "message shown while qBittorrent is not answering")
	)
	flag.Parse()

	page := gateway.Proxy{
		Target:      *target,
		Prefix:      *prefix,
		StripPrefix: true,
		Unavailable: *message,
		Scripts: []gateway.Script{
			{Name: "theme.js", Code: gateway.ThemeScript(nil)},
			{Name: "fygoos.js", Code: fygoosJS},
		},
	}
	fragment := page
	fragment.Scripts = nil
	pages, fragments := page.Handler(), fragment.Handler()
	h := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.Contains(r.URL.Path, "/views/") {
			fragments.ServeHTTP(w, r)
			return
		}
		pages.ServeHTTP(w, r)
	})

	log.Printf("forwarding %s to %s", *prefix, *target)
	if err := gateway.Serve(context.Background(), h, *socket, *settings); err != nil {
		log.Fatal(err)
	}
}
