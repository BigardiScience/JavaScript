"""Preenche a arte de campo a partir dos ícones pixel art existentes.

As armas com sprites dedicados ficam fora do gerador. A Espada Básica
preserva a lâmina do quadro antigo de combate.
"""
import re
from pathlib import Path
from PIL import Image

raiz = Path(__file__).resolve().parents[1]
catalogo = (raiz / "rpg" / "equipamento.gd").read_text()
for item, dados in re.findall(r'^\s*"([^"]+)": (\{[^\n]+\}),?$', catalogo, re.M):
    if '"categoria"' not in dados or not re.search(r'"slot": "(uma_mao|duas_maos)"', dados):
        continue
    destino = raiz / "sprites" / "armas" / f"{item}.png"
    if item in {"shirogane", "montante", "lamina_dragao_azul"}:
        continue
    if item == "espada_longa":
        fonte = Image.open(raiz / "sprites/tatsuya/lado_ataque_1.png").convert("RGBA")
        sprite = Image.new("RGBA", (48, 48))
        sprite.paste(fonte.crop((63, 51, 99, 72)), (9, 21))
        sprite.rotate(50, center=(10, 26), resample=Image.Resampling.NEAREST).save(destino)
    else:
        icone = Image.open(raiz / "sprites" / "icones" / f"{item}.png")
        icone.convert("RGBA").save(destino)
