#!/usr/bin/env python3
"""Copy photographed appearance variants into the character editor assets."""

import json
import shutil
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CAPTURES = ROOT / "txData/server/resources/volia/captures"
TARGET = ROOT / "src/UI/images/appearance"
SCENARIOS = {
    "hair_male": ("1", "hair"),
    "hair_female": ("2", "hair"),
    "eyebrows_male": ("1", "eyebrows"),
    "eyebrows_female": ("2", "eyebrows"),
    "beard_male": ("1", "beard"),
    "chestHair_male": ("1", "chestHair"),
    "ageing_male": ("1", "skinAgeing"),
    "ageing_female": ("2", "skinAgeing"),
}
EXCLUDED_VARIANTS = {
    "hair_male": {"gta:Male_Heist:0"},
    "hair_female": {"gta:Female_Heist:0"},
}


def main() -> None:
    mapping: dict[str, dict[str, dict[str, str]]] = {"1": {}, "2": {}}
    files: list[tuple[Path, Path]] = []
    for scenario, (gender, catalog) in SCENARIOS.items():
        source = CAPTURES / scenario
        manifest = json.loads((source / "manifest.json").read_text(encoding="utf-8"))
        entries: dict[str, str] = {}
        for item in manifest["items"]:
            code = item["metadata"]["code"]
            if code in EXCLUDED_VARIANTS.get(scenario, set()):
                continue
            # Позиція 18 волосся на грудях в грі виглядає так само, як «Без стилю».
            if scenario == "chestHair_male" and code == "native:16":
                continue
            if code in entries:
                raise ValueError(f"Duplicate variant {scenario}: {code}")
            image = Path(item["image"])
            if image.is_absolute() or image.parts[0] != "images" or len(image.parts) != 2 or image.suffix != ".webp":
                raise ValueError(f"Unexpected image path: {image}")
            source_image = source / image
            if not source_image.is_file():
                raise FileNotFoundError(source_image)
            files.append((source_image, Path(scenario) / image.name))
            entries[code] = f"{scenario}/{image.name}"
        mapping[gender][catalog] = entries

    # Готуємо весь набір поруч із чинним, щоб помилка імпорту не пошкодила редактор.
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".appearance-", dir=TARGET.parent) as temporary:
        staging = Path(temporary) / "prepared"
        backup = Path(temporary) / "previous"
        staging.mkdir()
        for source_image, relative_image in files:
            destination = staging / relative_image
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source_image, destination)
        (staging / "index.json").write_text(
            json.dumps(mapping, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
        had_previous = TARGET.exists()
        if had_previous:
            TARGET.rename(backup)
        try:
            staging.rename(TARGET)
        except OSError:
            if had_previous:
                backup.rename(TARGET)
            raise
    print(f"Copied {sum(len(catalog) for gender in mapping.values() for catalog in gender.values())} previews")


if __name__ == "__main__":
    main()
