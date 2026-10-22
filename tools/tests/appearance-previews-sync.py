import importlib.util
import json
import sys
import tempfile
from pathlib import Path
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("sync", Path(__file__).parents[1] / "sync-appearance-previews.py")
sync = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(sync)

with tempfile.TemporaryDirectory() as temporary:
    root = Path(temporary)
    sync.CAPTURES = root / "captures"
    sync.TARGET = root / "assets"
    sync.SCENARIOS = {"hair_male": ("1", "hair"), "hair_female": ("2", "hair")}
    sync.TARGET.mkdir()
    (sync.TARGET / "old.webp").write_bytes(b"old")
    (sync.TARGET / "index.json").write_text("old-index")
    for scenario in sync.SCENARIOS:
        source = sync.CAPTURES / scenario
        (source / "images").mkdir(parents=True)
        (source / "images/new.webp").write_bytes(b"new")
        excluded_code = next(iter(sync.EXCLUDED_VARIANTS[scenario]))
        (source / "images/excluded.webp").write_bytes(b"excluded")
        (source / "manifest.json").write_text(json.dumps({"items": [
            {"metadata": {"code": "new"}, "image": "images/new.webp"},
            {"metadata": {"code": excluded_code}, "image": "images/excluded.webp"},
        ]}))
    image = sync.CAPTURES / "hair_female/images/new.webp"
    image.unlink()
    try:
        sync.main()
        raise AssertionError("Missing image must fail")
    except FileNotFoundError:
        pass
    assert (sync.TARGET / "index.json").read_text() == "old-index"
    assert (sync.TARGET / "old.webp").read_bytes() == b"old"
    image.write_bytes(b"new")
    with patch.object(sync.shutil, "copy2", side_effect=OSError("copy failed")):
        try:
            sync.main()
            raise AssertionError("Copy error must fail")
        except OSError:
            pass
    assert (sync.TARGET / "old.webp").read_bytes() == b"old"
    assert (sync.TARGET / "index.json").read_text() == "old-index"
    original_rename = Path.rename

    def fail_install(path, target):
        if path.name == "prepared":
            raise OSError("install failed")
        return original_rename(path, target)

    with patch.object(Path, "rename", fail_install):
        try:
            sync.main()
            raise AssertionError("Install error must fail")
        except OSError:
            pass
    assert (sync.TARGET / "old.webp").read_bytes() == b"old"
    assert (sync.TARGET / "index.json").read_text() == "old-index"
    sync.main()
    assert not (sync.TARGET / "old.webp").exists()
    mapping = json.loads((sync.TARGET / "index.json").read_text())
    assert (sync.TARGET / mapping["2"]["hair"]["new"]).read_bytes() == b"new"
    for gender, scenario in (("1", "hair_male"), ("2", "hair_female")):
        excluded_code = next(iter(sync.EXCLUDED_VARIANTS[scenario]))
        assert excluded_code not in mapping[gender]["hair"]
        assert not (sync.TARGET / scenario / "excluded.webp").exists()
print("PASS: invalid inputs and copy failures preserve existing previews; excluded hairstyles do not enter the rebuilt catalog")
