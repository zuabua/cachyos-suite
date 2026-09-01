from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class NvmProfileTests(unittest.TestCase):
    def test_profile_supports_standard_and_legacy_nvm_locations(self) -> None:
        zshrc = (PROJECT_ROOT / "config/zsh/.zshrc").read_text(encoding="utf-8")
        standard = 'export NVM_DIR="${HOME}/.nvm"'
        legacy = 'export NVM_DIR="${HOME}/.config/nvm"'

        self.assertIn('if [[ -d "${HOME}/.nvm" ]]', zshrc)
        self.assertIn(standard, zshrc)
        self.assertIn(legacy, zshrc)
        self.assertLess(zshrc.index(standard), zshrc.index(legacy))
        self.assertIn("unset NVM_DIR", zshrc)
        self.assertIn('source "${NVM_DIR}/nvm.sh"', zshrc)

    def test_bootstrap_prepares_standard_path_only_for_new_installs(self) -> None:
        bootstrap = (PROJECT_ROOT / "install/bootstrap.sh").read_text(
            encoding="utf-8"
        )

        self.assertIn("prepare_nvm_install_location()", bootstrap)
        self.assertIn('if [[ -d "${HOME}/.nvm" ]]', bootstrap)
        self.assertIn('elif [[ -d "${HOME}/.config/nvm" ]]', bootstrap)
        self.assertIn('run mkdir -p -- "${HOME}/.nvm"', bootstrap)
        self.assertIn("prepare_nvm_install_location\n", bootstrap)


if __name__ == "__main__":
    unittest.main()
