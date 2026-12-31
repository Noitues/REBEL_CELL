import subprocess

from netrun_art.checks import reference as REF


def _git(repo, *args):
    subprocess.run(["git", "-C", str(repo), *args], check=True, capture_output=True)


def test_pin_reads_the_pinned_commit(tmp_path):
    repo = tmp_path / "art"
    (repo / "docs" / "concepts" / "city_all_corps").mkdir(parents=True)
    f = repo / "docs" / "concepts" / "city_all_corps" / "city_all_corps_night.png"
    _git(repo, "init", "-q")
    f.write_bytes(b"pinned-bytes")
    _git(repo, "add", "-A")
    _git(repo, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "a")
    sha = subprocess.run(["git", "-C", str(repo), "rev-parse", "--short=8", "HEAD"], capture_output=True, text=True).stdout.strip()
    f.write_bytes(b"regenerated-later")
    cfg = {"pairs": [{"images": {"p_city_night": {"role": "procedural", "path": "{C}/city_all_corps/city_all_corps_night.png"},
                                 "other": {"role": "custom", "path": "{C}/city_all_corps/city_all_corps_night.png"}}}]}
    concepts = str(repo / "docs" / "concepts")
    imgs, missing = REF.collect(cfg, concepts, pins={"p_city_night": sha}, repo=str(repo), cache_dir=str(tmp_path / "cache"))
    assert missing == [] and imgs["p_city_night"]["pinned"] == sha
    assert open(imgs["p_city_night"]["path"], "rb").read() == b"pinned-bytes"
    assert open(imgs["other"]["path"], "rb").read() == b"regenerated-later"          # unpinned ids read the disk
    imgs, missing = REF.collect(cfg, concepts, pins={"p_city_night": "deadbeef"}, repo=str(repo), cache_dir=str(tmp_path / "c2"))
    assert "p_city_night" not in imgs and any("pinned deadbeef" in m for m in missing)   # never silently replaced


def test_pin_default_names_the_commit():
    assert REF.PINS == {"p_city_night": "ded90765"}
