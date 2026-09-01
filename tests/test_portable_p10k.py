from __future__ import annotations

import unittest
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]


class PortablePowerlevel10kTests(unittest.TestCase):
    def test_authored_prompt_is_managed_and_installed_at_the_conventional_path(self) -> None:
        prompt = PROJECT_ROOT / "config" / "zsh" / "p10k.zsh"
        self.assertTrue(prompt.is_file())
        source = prompt.read_text(encoding="utf-8")
        self.assertIn("POWERLEVEL9K_LEFT_PROMPT_ELEMENTS", source)
        self.assertIn("POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS", source)

        bootstrap = (PROJECT_ROOT / "install" / "bootstrap.sh").read_text(encoding="utf-8")
        self.assertIn(
            'link_path "${PROJECT_ROOT}/config/zsh/p10k.zsh" "${HOME}/.p10k.zsh"',
            bootstrap,
        )

        zshrc = (PROJECT_ROOT / "config" / "zsh" / ".zshrc").read_text(encoding="utf-8")
        self.assertIn('source "${HOME}/.p10k.zsh"', zshrc)


if __name__ == "__main__":
    unittest.main()
