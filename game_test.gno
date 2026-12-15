package heavenlypeak

import (
	"chain"
	"strings"
	"testing"

	"gno.land/p/nt/avl/v0"
)

var (
	alice = chain.PackageAddress("gno.land/r/test/alice")
	bob   = chain.PackageAddress("gno.land/r/test/bob")
	carol = chain.PackageAddress("gno.land/r/test/carol")
)

func reset() {
	byAddr = avl.Tree{}
	byName = avl.Tree{}
	chronicle = nil
	stele = nil
	totalEvent = 0
}

func mustAbort(t *testing.T, want string, f func()) {
	t.Helper()
	r := revive(f)
	if r == nil {
		t.Fatalf("expected abort containing %q, got none", want)
	}
	got := r.(string)
	if !strings.Contains(got, want) {
		t.Fatalf("expected abort containing %q, got %q", want, got)
	}
}

func TestJoin(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	c := getByAddr(alice)
	if c == nil || c.Sect != SectHua || c.Stage != 0 {
		t.Fatalf("alice not joined correctly")
	}
	mustAbort(t, "already joined", func() { Join(cross(cur), "Alice2", "tang") })

	testing.SetRealm(testing.NewUserRealm(bob))
	mustAbort(t, "unknown sect", func() { Join(cross(cur), "Bob", "shaolin") })
	mustAbort(t, "already known", func() { Join(cross(cur), "alice", "demon") })
	mustAbort(t, "letters, numbers", func() { Join(cross(cur), "Bob Smith", "demon") })
	Join(cross(cur), "Bob", "DEMON")
	if getByAddr(bob).Sect != SectDemon {
		t.Fatalf("sect should be case-insensitive")
	}
}

func TestSecludeAndEmerge(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	mustAbort(t, "not in seclusion", func() { Emerge(cross(cur)) })
	Seclude(cross(cur))
	mustAbort(t, "already in seclusion", func() { Seclude(cross(cur)) })
	testing.SkipHeights(10)
	Emerge(cross(cur))
	c := getByAddr(alice)
	if c.Banked != 20 { // 10 blocks x 2 qi at Mortal
		t.Fatalf("expected 20 banked qi, got %d", c.Banked)
	}
	if c.SecludedSince != 0 {
		t.Fatalf("should have left seclusion")
	}
}

func TestQiDeviation(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	Seclude(cross(cur))
	testing.SkipHeights(100) // 200 raw qi, capacity at Mortal is 120
	Emerge(cross(cur))
	c := getByAddr(alice)
	if c.Banked != 60 {
		t.Fatalf("deviation should salvage half of capacity (60), got %d", c.Banked)
	}
	mustAbort(t, "wounded", func() { Seclude(cross(cur)) })
	testing.SkipHeights(woundBlocks)
	Seclude(cross(cur))
}

func TestBreakthroughAndAscension(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	mustAbort(t, "you need 60 banked qi", func() { Breakthrough(cross(cur)) })
	c := getByAddr(alice)
	c.Banked = 10000
	for i := 0; i < ascensionStage; i++ {
		Breakthrough(cross(cur))
	}
	if c.Stage != ascensionStage {
		t.Fatalf("expected ascension, got stage %d", c.Stage)
	}
	if len(stele) != 1 || stele[0].Name != "Alice" {
		t.Fatalf("alice should be on the stele")
	}
	mustAbort(t, "nothing above", func() { Breakthrough(cross(cur)) })
	mustAbort(t, "already ascended", func() { Seclude(cross(cur)) })
}

func TestAmbushWins(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	testing.SetRealm(testing.NewUserRealm(bob))
	Join(cross(cur), "Bob", "demon")
	getByAddr(bob).Stage = 1 // power 200 vs alice 100

	testing.SetRealm(testing.NewUserRealm(alice))
	Seclude(cross(cur))
	testing.SkipHeights(30) // 60 qi gathered

	testing.SetRealm(testing.NewUserRealm(bob))
	mustAbort(t, "yourself", func() { Ambush(cross(cur), "Bob") })
	Ambush(cross(cur), "alice")
	a, b := getByAddr(alice), getByAddr(bob)
	if b.Banked != 30 || b.AmbushWins != 1 {
		t.Fatalf("bob should steal 30 qi, has %d", b.Banked)
	}
	if a.SecludedSince != 0 || a.Banked != 0 {
		t.Fatalf("alice's seclusion should be broken with nothing banked")
	}
	mustAbort(t, "not in seclusion", func() { Ambush(cross(cur), "alice") })
}

func TestGuardRepelsAmbush(cur realm, t *testing.T) {
	reset()
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	testing.SetRealm(testing.NewUserRealm(carol))
	Join(cross(cur), "Carol", "hua")
	testing.SetRealm(testing.NewUserRealm(bob))
	Join(cross(cur), "Bob", "tang")
	getByAddr(bob).Stage = 1   // attack 200
	getByAddr(bob).Banked = 50 // attack 210
	getByAddr(carol).Stage = 3 // power 400, adds 200 as guard

	testing.SetRealm(testing.NewUserRealm(alice))
	Seclude(cross(cur))
	testing.SetRealm(testing.NewUserRealm(bob))
	mustAbort(t, "own sect", func() { Guard(cross(cur), "Alice") })
	testing.SetRealm(testing.NewUserRealm(carol))
	Guard(cross(cur), "Alice")
	testing.SkipHeights(5)

	testing.SetRealm(testing.NewUserRealm(bob))
	Ambush(cross(cur), "Alice") // 210 vs 100 + 200
	a, b := getByAddr(alice), getByAddr(bob)
	if a.SecludedSince == 0 {
		t.Fatalf("alice should still be in seclusion")
	}
	if b.AmbushLosses != 1 || b.Banked != 45 || a.Banked != 5 {
		t.Fatalf("bob should pay 10%% (5 qi) to alice: bob %d alice %d", b.Banked, a.Banked)
	}
	mustAbort(t, "wounded", func() { Ambush(cross(cur), "Alice") })
}

func TestPeakHolder(cur realm, t *testing.T) {
	reset()
	if peakHolder() != "" {
		t.Fatalf("peak should start unclaimed")
	}
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	testing.SetRealm(testing.NewUserRealm(bob))
	Join(cross(cur), "Bob", "tang")
	getByAddr(bob).Stage = 2
	if peakHolder() != SectTang {
		t.Fatalf("tang should hold the peak")
	}
}

func TestRender(cur realm, t *testing.T) {
	reset()
	home := Render("")
	if !strings.Contains(home, "# Heavenly Peak") || !strings.Contains(home, "unclaimed") {
		t.Fatalf("empty home page is wrong:\n%s", home)
	}
	testing.SetRealm(testing.NewUserRealm(alice))
	Join(cross(cur), "Alice", "hua")
	Seclude(cross(cur))
	testing.SkipHeights(3)
	home = Render("")
	for _, want := range []string{"In Seclusion Now", "func=Ambush&target=Alice", ":c/Alice", "data:image/svg+xml;base64,"} {
		if !strings.Contains(home, want) {
			t.Fatalf("home page missing %q:\n%s", want, home)
		}
	}
	page := Render("c/alice")
	if !strings.Contains(page, "# Alice") || !strings.Contains(page, "6 qi gathered") {
		t.Fatalf("cultivator page is wrong:\n%s", page)
	}
	if !strings.Contains(Render("chronicle"), "closed-door cultivation") {
		t.Fatalf("chronicle should record seclusion")
	}
	if !strings.Contains(Render("c/nobody"), "Unknown cultivator") {
		t.Fatalf("unknown cultivator page is wrong")
	}
}
