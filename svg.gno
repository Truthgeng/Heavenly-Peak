package heavenlypeak

import (
	"encoding/base64"
	"strings"

	"gno.land/p/nt/ufmt/v0"
)

const (
	inkDark  = "#0E0B09"
	inkMid   = "#1E1814"
	gold     = "#D9AE5B"
	paleGold = "#F1E3BE"
	mist     = "#8C8173"
)

// hill positions for each sect on the map: peak x, peak y, base left, base right.
var hills = map[string][4]int{
	SectHua:   {150, 150, 10, 300},
	SectTang:  {570, 150, 420, 710},
	SectDemon: {360, 200, 215, 505},
}

// mapSVG draws the Heavenly Peak, the three sect mountains, a flag in the
// holder's colour, and a glowing lantern for everyone in seclusion.
func mapSVG(now int64) string {
	var b strings.Builder
	b.WriteString(`<svg xmlns="http://www.w3.org/2000/svg" width="720" height="330" viewBox="0 0 720 330">`)
	b.WriteString(`<defs>`)
	b.WriteString(`<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1A1322"/><stop offset="1" stop-color="` + inkDark + `"/></linearGradient>`)
	b.WriteString(`<radialGradient id="glow"><stop offset="0" stop-color="#FFE9A8" stop-opacity="1"/><stop offset="1" stop-color="#FFE9A8" stop-opacity="0"/></radialGradient>`)
	b.WriteString(`</defs>`)
	b.WriteString(`<rect width="720" height="330" fill="url(#sky)"/>`)
	// moon and stars
	b.WriteString(`<circle cx="628" cy="58" r="30" fill="` + paleGold + `" opacity="0.92"/>`)
	b.WriteString(`<circle cx="640" cy="50" r="30" fill="#1A1322" opacity="0.55"/>`)
	for _, s := range [][2]int{{40, 150}, {120, 100}, {255, 110}, {300, 70}, {470, 40}, {530, 90}, {690, 120}, {40, 120}} {
		b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="1.4" fill="%s" opacity="0.7"/>`, s[0], s[1], paleGold))
	}
	// distant ridge
	b.WriteString(`<polygon points="0,250 80,200 170,230 260,185 360,215 470,180 560,225 650,190 720,215 720,330 0,330" fill="#231B24" opacity="0.8"/>`)
	// the Heavenly Peak
	b.WriteString(`<polygon points="360,46 230,290 490,290" fill="` + inkMid + `" stroke="` + gold + `" stroke-width="1.5"/>`)
	b.WriteString(`<polygon points="360,46 334,96 352,90 366,104 384,94" fill="` + paleGold + `" opacity="0.85"/>`)

	holder := peakHolder()
	flag := mist
	label := "UNCLAIMED"
	if holder != "" {
		flag = sectColors[holder]
		label = strings.ToUpper(sectNames[holder])
	}
	b.WriteString(`<line x1="360" y1="46" x2="360" y2="10" stroke="` + paleGold + `" stroke-width="2"/>`)
	b.WriteString(`<polygon points="360,10 398,18 360,28" fill="` + flag + `"/>`)
	b.WriteString(`<text x="404" y="24" font-family="Georgia, serif" font-size="11" letter-spacing="2" fill="` + paleGold + `">` + label + `</text>`)

	// sect mountains, in front
	for _, s := range sectOrder {
		h := hills[s]
		color := sectColors[s]
		b.WriteString(ufmt.Sprintf(`<polygon points="%d,%d %d,300 %d,300" fill="%s" stroke="%s" stroke-width="2"/>`,
			h[0], h[1], h[2], h[3], inkMid, color))
		b.WriteString(ufmt.Sprintf(`<polygon points="%d,%d %d,%d %d,%d" fill="%s" opacity="0.35"/>`,
			h[0], h[1], h[0]-30, h[1]+50, h[0]+30, h[1]+50, color))
	}

	// lanterns: one per secluded cultivator, on their sect's mountain
	counts := map[string]int{}
	for _, c := range secludedList() {
		h := hills[c.Sect]
		i := counts[c.Sect]
		counts[c.Sect] = i + 1
		x := h[0] - 40 + (i%5)*20
		y := h[1] + 70 + (i/5)*22
		r := 9
		if _, dev := pendingQi(c, now); dev {
			r = 14
		}
		b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="%d" fill="url(#glow)"/>`, x, y, r))
		b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="2.5" fill="#FFF4D2"/>`, x, y))
	}

	// ground and labels
	b.WriteString(`<rect x="0" y="300" width="720" height="30" fill="` + inkDark + `"/>`)
	for _, s := range sectOrder {
		h := hills[s]
		st, _, m := sectScore(s)
		b.WriteString(ufmt.Sprintf(`<text x="%d" y="314" text-anchor="middle" font-family="Georgia, serif" font-size="13" fill="%s">%s</text>`,
			h[0], sectColors[s], sectNames[s]))
		b.WriteString(ufmt.Sprintf(`<text x="%d" y="327" text-anchor="middle" font-family="Georgia, serif" font-size="10" fill="%s">%d disciples · %d stages · %d in seclusion</text>`,
			h[0], mist, m, st, counts[s]))
	}
	b.WriteString(`<text x="16" y="28" font-family="Georgia, serif" font-size="18" letter-spacing="4" fill="` + gold + `">HEAVENLY PEAK</text>`)
	b.WriteString(ufmt.Sprintf(`<text x="16" y="46" font-family="Georgia, serif" font-size="10" fill="%s">block %d</text>`, mist, now))
	b.WriteString(`</svg>`)
	return img("The Heavenly Peak", b.String())
}

// pathSVG draws a cultivator's seven stages as a rising path, with their
// banked qi toward the next breakthrough and their current seclusion.
func pathSVG(c *Cultivator, now int64) string {
	color := sectColors[c.Sect]
	short := []string{"Mortal", "Body", "Qi Cond.", "Foundation", "Core", "Nascent", "Ascension"}
	var b strings.Builder
	b.WriteString(`<svg xmlns="http://www.w3.org/2000/svg" width="720" height="250" viewBox="0 0 720 250">`)
	b.WriteString(`<rect width="720" height="250" fill="` + inkDark + `"/>`)
	b.WriteString(`<text x="20" y="30" font-family="Georgia, serif" font-size="18" letter-spacing="3" fill="` + gold + `">` + strings.ToUpper(c.Name) + `</text>`)
	b.WriteString(`<text x="20" y="48" font-family="Georgia, serif" font-size="11" fill="` + color + `">` + sectNames[c.Sect] + `</text>`)

	// path
	pts := ""
	for i := 0; i < 7; i++ {
		x, y := stageXY(i)
		pts += ufmt.Sprintf("%d,%d ", x, y)
	}
	b.WriteString(`<polyline points="` + strings.TrimSpace(pts) + `" fill="none" stroke="#3A3029" stroke-width="3"/>`)
	if c.Stage > 0 {
		done := ""
		for i := 0; i <= c.Stage; i++ {
			x, y := stageXY(i)
			done += ufmt.Sprintf("%d,%d ", x, y)
		}
		b.WriteString(`<polyline points="` + strings.TrimSpace(done) + `" fill="none" stroke="` + gold + `" stroke-width="3"/>`)
	}
	for i := 0; i < 7; i++ {
		x, y := stageXY(i)
		switch {
		case i < c.Stage:
			b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="9" fill="%s"/>`, x, y, gold))
		case i == c.Stage:
			b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="18" fill="%s" opacity="0.25"/>`, x, y, color))
			b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="11" fill="%s" stroke="%s" stroke-width="3"/>`, x, y, gold, color))
		default:
			b.WriteString(ufmt.Sprintf(`<circle cx="%d" cy="%d" r="8" fill="%s" stroke="#3A3029" stroke-width="2"/>`, x, y, inkDark))
		}
		fill := mist
		if i <= c.Stage {
			fill = paleGold
		}
		b.WriteString(ufmt.Sprintf(`<text x="%d" y="%d" text-anchor="middle" font-family="Georgia, serif" font-size="10" fill="%s">%s</text>`, x, y+26, fill, short[i]))
	}

	// bars
	if c.Stage < ascensionStage {
		cost := breakthroughCost[c.Stage]
		bar(&b, 20, 196, "Banked qi toward "+stageNames[c.Stage+1], c.Banked, cost, gold)
		qi, dev := pendingQi(c, now)
		label := "Seclusion qi"
		barColor := color
		if dev {
			label = "QI DEVIATION, emerge now"
			barColor = "#FF5A3C"
		} else if c.SecludedSince == 0 {
			label = "Not in seclusion"
		}
		bar(&b, 380, 196, label, qi, capacity(c.Stage), barColor)
	} else {
		b.WriteString(`<text x="360" y="215" text-anchor="middle" font-family="Georgia, serif" font-size="14" letter-spacing="3" fill="` + gold + `">ASCENDED</text>`)
	}
	b.WriteString(`</svg>`)
	return img(c.Name+"'s path", b.String())
}

func stageXY(i int) (int, int) {
	return 60 + i*100, 150 - i*14
}

func bar(b *strings.Builder, x, y int, label string, val, max int64, color string) {
	w := 320
	fillW := 0
	if max > 0 {
		v := val
		if v > max {
			v = max
		}
		fillW = int(v * int64(w) / max)
	}
	b.WriteString(ufmt.Sprintf(`<text x="%d" y="%d" font-family="Georgia, serif" font-size="10" fill="%s">%s · %d / %d</text>`, x, y, mist, label, val, max))
	b.WriteString(ufmt.Sprintf(`<rect x="%d" y="%d" width="%d" height="10" rx="5" fill="#2A221C"/>`, x, y+8, w))
	if fillW > 0 {
		b.WriteString(ufmt.Sprintf(`<rect x="%d" y="%d" width="%d" height="10" rx="5" fill="%s"/>`, x, y+8, fillW, color))
	}
}

func img(alt, svg string) string {
	return "![" + alt + "](data:image/svg+xml;base64," + base64.StdEncoding.EncodeToString([]byte(svg)) + ")"
}
