package heavenlypeak

import (
	"encoding/base64"
	"strings"
	"testing"
)

func decodeGraphic(t *testing.T, md string) string {
	t.Helper()
	const prefix = "(data:image/svg+xml;base64,"
	i := strings.Index(md, prefix)
	if i < 0 {
		t.Fatal("missing SVG image")
	}
	tail := md[i+len(prefix):]
	j := strings.Index(tail, ")")
	if j < 0 {
		t.Fatal("unclosed image link")
	}
	raw, err := base64.StdEncoding.DecodeString(tail[:j])
	if err != nil {
		t.Fatal(err)
	}
	return string(raw)
}

func TestAtlasGraphics(cur realm, t *testing.T) {
	reset()
	graphicsContains(t, decodeGraphic(t, Render("")), []string{"Unclaimed", "Mount Hua Sect", "Tang Clan", "Heavenly Demon Cult", "0 in seclusion"})
	c := &Cultivator{Name: "Pine", Sect: SectHua, Stage: 2, SecludedSince: 1, Banked: 251}
	byAddr.Set(alice.String(), c)
	graphicsContains(t, decodeGraphic(t, mapSVG(500)), []string{"BLOCK 500", "SUMMIT CONTROL", "1 in seclusion", "1 in deviation"})
	graphicsContains(t, decodeGraphic(t, pathSVG(c, 500)), []string{"QI DEVIATION", "251 / 300", "Qi Condensation", "Ascension"})
	c.Stage = ascensionStage
	graphicsContains(t, decodeGraphic(t, pathSVG(c, 500)), []string{"HEAVENLY ASCENSION"})
}

func graphicsContains(t *testing.T, svg string, wants []string) {
	t.Helper()
	for _, w := range wants {
		if !strings.Contains(svg, w) {
			t.Fatalf("SVG missing %q", w)
		}
	}
}
