"""Gera os ícones de inventário do Negridão (sprites/icones/<id>.png, 48x48) e os
ícones de espaço vazio (sprites/icones/vazio_<slot>.png).

Estilo: pixel art 16-bit, contorno azul-marinho de 1px, sombreado em 3 tons
(luz vinda do alto à esquerda), paleta do Tatsuya e dourado do menu (#EDBD81).
Rodar da raiz do projeto:  python ferramentas/gerar_icones.py
Substitua qualquer PNG por arte própria com o mesmo nome quando quiser.
"""
import math
import os
from PIL import Image, ImageDraw

T = 48
OUT = os.path.join(os.path.dirname(__file__), "..", "sprites", "icones")
CONTORNO = (11, 16, 32, 255)

# Material: (base, luz, sombra)
M = {
    "aco": ((138, 149, 168), (216, 224, 234), (78, 88, 106)),
    "aco_escuro": ((91, 100, 119), (150, 160, 178), (48, 54, 68)),
    "gelo": ((143, 227, 255), (242, 245, 250), (30, 200, 200)),
    "madeira": ((138, 90, 52), (180, 122, 72), (90, 56, 32)),
    "couro": ((107, 74, 51), (142, 103, 69), (63, 42, 28)),
    "couro_preto": ((44, 47, 58), (78, 84, 100), (24, 26, 33)),
    "ouro": ((237, 189, 129), (255, 226, 176), (176, 132, 78)),
    "branco": ((230, 235, 242), (255, 255, 255), (169, 180, 196)),
    "turquesa": ((30, 200, 200), (143, 227, 255), (16, 120, 128)),
    "pele": ((150, 112, 72), (186, 146, 98), (102, 72, 44)),
    "tecido": ((170, 160, 140), (205, 196, 176), (120, 110, 94)),
    "vermelho": ((176, 32, 46), (220, 80, 90), (110, 16, 28)),
}


class Icone:
    def __init__(self):
        self.camadas = []  # (mascara, material)

    def nova(self, material):
        img = Image.new("L", (T, T), 0)
        self.camadas.append((img, material))
        return ImageDraw.Draw(img)

    def render(self):
        out = Image.new("RGBA", (T, T), (0, 0, 0, 0))
        uniao = Image.new("L", (T, T), 0)
        for mask, mat in self.camadas:
            base, luz, sombra = M[mat]
            px = mask.load()
            o = out.load()
            for y in range(T):
                for x in range(T):
                    if px[x, y] == 0:
                        continue
                    cima = y == 0 or x == 0 or px[x - 1, y - 1] == 0 or px[x, y - 1] == 0
                    baixo = y == T - 1 or x == T - 1 or px[x + 1, y + 1] == 0 or px[x, y + 1] == 0
                    cor = luz if cima and not baixo else sombra if baixo and not cima else base
                    o[x, y] = cor + (255,)
            uniao.paste(255, mask=mask)
        # contorno de 1px por fora
        u = uniao.load()
        o = out.load()
        for y in range(T):
            for x in range(T):
                if u[x, y]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < T and 0 <= ny < T and u[nx, ny]:
                        o[x, y] = CONTORNO
                        break
        return out


def faixa(d, p0, p1, w0, w1=None):
    """Polígono de p0 a p1 com largura w0 (em p0) e w1 (em p1)."""
    w1 = w0 if w1 is None else w1
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    n = math.hypot(dx, dy) or 1
    px, py = -dy / n, dx / n
    pts = [
        (p0[0] + px * w0 / 2, p0[1] + py * w0 / 2),
        (p1[0] + px * w1 / 2, p1[1] + py * w1 / 2),
        (p1[0] - px * w1 / 2, p1[1] - py * w1 / 2),
        (p0[0] - px * w0 / 2, p0[1] - py * w0 / 2),
    ]
    d.polygon(pts, fill=255)


def ao_longo(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


# ---------------------------------------------------------------- armas
def espada(comprimento=1.0, largura=5, lamina="aco", cabo="couro_preto", guarda="ouro", curva=0.0, ponta_fina=False, serrilhada=False):
    ic = Icone()
    cabo_a, cabo_b = (8, 40), (15, 33)
    tip = (15 + 25 * comprimento, 33 - 25 * comprimento)
    d = ic.nova(lamina)
    if curva:
        passos = 8
        prev = cabo_b
        for i in range(1, passos + 1):
            t = i / passos
            p = ao_longo(cabo_b, tip, t)
            off = math.sin(t * math.pi) * curva
            p = (p[0] + off, p[1] + off)
            faixa(d, prev, p, largura * (1 - 0.6 * (i - 1) / passos), largura * (1 - 0.6 * i / passos))
            prev = p
    else:
        faixa(d, cabo_b, tip, largura, 1 if ponta_fina else max(2, largura - 2))
    if serrilhada:
        for i in range(2, 9, 2):
            p = ao_longo(cabo_b, tip, i / 10)
            d.rectangle([p[0], p[1], p[0] + 1, p[1] + 1], fill=255)
    g = ic.nova(guarda)
    faixa(g, (cabo_b[0] - 4, cabo_b[1] - 4), (cabo_b[0] + 4, cabo_b[1] + 4), 3)
    c = ic.nova(cabo)
    faixa(c, cabo_a, cabo_b, 3)
    p = ic.nova(guarda)
    p.ellipse([cabo_a[0] - 2, cabo_a[1] - 2, cabo_a[0] + 2, cabo_a[1] + 2], fill=255)
    return ic


def haste(material_haste="madeira", comprimento=1.0):
    ic = Icone()
    a = (6, 42)
    b = (6 + 34 * comprimento, 42 - 34 * comprimento)
    faixa(ic.nova(material_haste), a, b, 3)
    return ic, a, b


def machado(tamanho=1.0, duas=False):
    ic, a, b = haste("madeira", 0.95 if duas else 0.8)
    d = ic.nova("aco")
    cx, cy = b[0] - 3, b[1] + 3
    r = 7 * tamanho
    d.pieslice([cx - r, cy - r - 4, cx + r + 4, cy + r], 200, 340, fill=255)
    if duas:
        d.pieslice([cx - r - 6, cy - r + 2, cx + r - 2, cy + r + 6], 20, 160, fill=255)
    return ic


def martelo(material="aco", cabeca=6, cravos=False, madeira_toda=False, grossura=9):
    ic, a, b = haste("madeira", 0.8)
    if madeira_toda:
        d = ic.nova("madeira")
        faixa(d, ao_longo(a, b, 0.5), b, 4, grossura)
        if grossura > 9:
            n = ic.nova("aco_escuro")
            for t in (0.7, 0.85):
                p = ao_longo(a, b, t)
                n.rectangle([p[0] - 1, p[1] - 1, p[0], p[1]], fill=255)
        return ic
    d = ic.nova(material)
    cx, cy = b
    faixa(d, (cx - cabeca, cy - cabeca + 3), (cx + cabeca - 3, cy + cabeca), 7)
    if cravos:
        for ox, oy in ((-6, -6), (5, -6), (-6, 5), (5, 5)):
            d.rectangle([cx + ox, cy + oy, cx + ox + 1, cy + oy + 1], fill=255)
    return ic


def lanca(ponta="lanca", comprimento=1.0):
    ic, a, b = haste("madeira", comprimento)
    d = ic.nova("aco")
    tip = (b[0] + 6, b[1] - 6)
    if ponta == "lanca":
        faixa(d, b, tip, 5, 1)
    elif ponta == "tridente":
        for off in (-4, 0, 4):
            faixa(d, (b[0] + off * 0.7, b[1] + off * 0.7), (tip[0] + off * 0.7, tip[1] + off * 0.7), 2, 1)
        faixa(d, (b[0] - 3, b[1] - 3 + 6), (b[0] + 3 + 3, b[1] - 3), 2)
    elif ponta == "alabarda":
        faixa(d, b, tip, 3, 1)
        d.pieslice([b[0] - 9, b[1] - 3, b[0] + 3, b[1] + 9], 200, 340, fill=255)
    elif ponta == "gadanho":
        d.arc([b[0] - 16, b[1] - 6, b[0] + 4, b[1] + 14], 180, 300, fill=255, width=3)
    elif ponta == "foice":
        d.arc([b[0] - 10, b[1] - 4, b[0] + 4, b[1] + 10], 180, 320, fill=255, width=3)
    elif ponta == "picareta":
        faixa(d, (b[0] - 9, b[1] - 1), (b[0] + 8, b[1] + 2), 3, 1)
        faixa(d, (b[0] - 9, b[1] - 1), (b[0] - 3, b[1] - 2), 3, 1)
    return ic


def mangual():
    ic, a, b = haste("madeira", 0.55)
    c = ic.nova("aco_escuro")
    p = b
    for i in range(4):
        q = (p[0] + 3, p[1] - 1)
        c.rectangle([q[0] - 1, q[1] - 1, q[0] + 1, q[1] + 1], fill=255)
        p = q
    d = ic.nova("aco")
    d.ellipse([p[0] - 1, p[1] - 9, p[0] + 9, p[1] + 1], fill=255)
    for ox, oy in ((4, -11), (11, -4), (4, 3), (-3, -4)):
        d.rectangle([p[0] + ox, p[1] + oy, p[0] + ox + 1, p[1] + oy + 1], fill=255)
    return ic


def bordao():
    ic = Icone()
    faixa(ic.nova("madeira"), (6, 42), (42, 6), 4)
    d = ic.nova("aco")
    for p in ((6, 42), (42, 6)):
        d.rectangle([p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2], fill=255)
    return ic


# ---------------------------------------------------------------- armaduras
def armadura(material="couro", detalhe=None, gola=None, pesada=False, cor_detalhe="aco"):
    ic = Icone()
    d = ic.nova(material)
    d.polygon([(12, 10), (19, 8), (24, 12), (29, 8), (36, 10), (41, 18), (37, 22), (36, 40), (12, 40), (11, 22), (7, 18)], fill=255)
    if pesada:
        o = ic.nova("aco")
        o.ellipse([5, 9, 15, 19], fill=255)
        o.ellipse([33, 9, 43, 19], fill=255)
    if detalhe:
        x = ic.nova(cor_detalhe)
        if detalhe == "rebites":
            for y in range(16, 38, 5):
                for xx in range(15, 35, 5):
                    x.point((xx, y), fill=255)
        elif detalhe == "escamas":
            for y in range(15, 38, 4):
                for xx in range(14 + (y % 8) // 2, 35, 4):
                    x.arc([xx - 2, y - 2, xx + 2, y + 2], 0, 180, fill=255)
        elif detalhe == "aneis":
            for y in range(14, 39, 2):
                for xx in range(14 + (y % 4) // 2, 35, 2):
                    if (xx + y) % 4 == 0:
                        x.point((xx, y), fill=255)
        elif detalhe == "faixas":
            for y in range(16, 38, 5):
                x.line([(13, y), (35, y)], fill=255, width=2)
        elif detalhe == "placa":
            x.polygon([(16, 14), (32, 14), (30, 30), (24, 34), (18, 30)], fill=255)
        elif detalhe == "costura":
            for y in range(14, 38, 4):
                x.point((24, y), fill=255)
        elif detalhe == "pelos":
            for xx in range(12, 37, 3):
                x.line([(xx, 38), (xx + 1, 41)], fill=255)
            for xx in range(9, 40, 3):
                x.line([(xx, 17), (xx + 1, 14)], fill=255)
    if gola:
        g = ic.nova(gola)
        g.polygon([(19, 8), (24, 15), (29, 8), (27, 7), (24, 11), (21, 7)], fill=255)
    return ic


def uniforme():
    ic = armadura("branco", gola="turquesa")
    t = ic.nova("turquesa")
    t.line([(24, 15), (24, 40)], fill=255)
    t.line([(8, 18), (12, 22)], fill=255, width=2)
    t.line([(40, 18), (36, 22)], fill=255, width=2)
    p = ic.nova("couro_preto")
    p.polygon([(22, 15), (26, 15), (25, 22), (23, 22)], fill=255)
    return ic


def escudo(pesado=False):
    ic = Icone()
    if pesado:
        borda = ic.nova("branco")
        borda.polygon([(10, 7), (38, 7), (38, 24), (24, 42), (10, 24)], fill=255)
        d = ic.nova("aco_escuro")
        d.polygon([(13, 10), (35, 10), (35, 23), (24, 38), (13, 23)], fill=255)
        e = ic.nova("turquesa")
        e.polygon([(24, 14), (29, 20), (24, 30), (19, 20)], fill=255)
    else:
        b = ic.nova("aco")
        b.ellipse([8, 8, 40, 40], fill=255)
        d = ic.nova("madeira")
        d.ellipse([12, 12, 36, 36], fill=255)
        e = ic.nova("turquesa")
        e.ellipse([20, 20, 28, 28], fill=255)
    return ic


def elmo():
    ic = Icone()
    d = ic.nova("branco")
    d.chord([10, 8, 38, 40], 180, 360, fill=255)
    d.rectangle([10, 24, 38, 40], fill=255)
    v = ic.nova("turquesa")
    v.rectangle([14, 24, 34, 27], fill=255)
    c = ic.nova("ouro")
    c.polygon([(22, 6), (26, 6), (25, 16), (23, 16)], fill=255)
    return ic


def luvas():
    ic = Icone()
    for ox in (0, 18):
        d = ic.nova("couro_preto")
        d.rounded_rectangle([8 + ox, 14, 22 + ox, 34], 3, fill=255)
        d.rectangle([9 + ox, 32, 21 + ox, 40], fill=255)
        f = ic.nova("turquesa")
        f.rectangle([8 + ox, 32, 22 + ox, 34], fill=255)
    return ic


def calcas():
    ic = Icone()
    d = ic.nova("couro_preto")
    d.polygon([(12, 8), (36, 8), (38, 42), (28, 42), (24, 20), (20, 42), (10, 42)], fill=255)
    c = ic.nova("couro")
    c.rectangle([12, 8, 36, 11], fill=255)
    return ic


def botas():
    ic = Icone()
    for ox in (0, 17):
        d = ic.nova("couro")
        d.polygon([(10 + ox, 10), (19 + ox, 10), (19 + ox, 32), (25 + ox, 34), (25 + ox, 40), (8 + ox, 40), (9 + ox, 30)], fill=255)
        s = ic.nova("couro_preto")
        s.rectangle([8 + ox, 38, 25 + ox, 40], fill=255)
    return ic


def montante_desenho(cruel=False):
    return espada(1.12, 6, guarda="ouro")


ITENS = {
    # Negridão
    "shirogane": lambda: espada(1.05, 5, lamina="gelo", cabo="turquesa", guarda="branco", curva=2.5),
    "uniforme": uniforme,
    "elmo_kaiho": elmo,
    "luvas_aderentes": luvas,
    "calcas_viagem": calcas,
    "botas_campo": botas,
    # armas simples
    "adaga": lambda: espada(0.45, 4, ponta_fina=True, guarda="aco_escuro"),
    "espada_curta": lambda: espada(0.7, 5, guarda="aco_escuro"),
    "foice": lambda: lanca("foice", 0.6),
    "clava": lambda: martelo(madeira_toda=True, grossura=7),
    "lanca": lambda: lanca("lanca", 1.0),
    "maca": lambda: martelo("aco", 5, cravos=True),
    "bordao": bordao,
    "pique": lambda: lanca("lanca", 1.08),
    "tacape": lambda: martelo(madeira_toda=True, grossura=12),
    # armas marciais
    "machadinha": lambda: machado(0.8),
    "cimitarra": lambda: espada(0.95, 5, curva=4),
    "espada_longa": lambda: espada(1.0, 5),
    "espada_longa_cruel": lambda: espada(1.0, 5, lamina="aco_escuro", guarda="vermelho", serrilhada=True),
    "florete": lambda: espada(1.0, 3, ponta_fina=True),
    "machado_batalha": lambda: machado(1.0),
    "mangual": mangual,
    "martelo_guerra": lambda: martelo("aco", 7),
    "picareta": lambda: lanca("picareta", 0.85),
    "tridente": lambda: lanca("tridente", 1.0),
    "alabarda": lambda: lanca("alabarda", 1.0),
    "alfange": lambda: espada(1.1, 6, curva=5),
    "gadanho": lambda: lanca("gadanho", 1.0),
    "machado_guerra": lambda: machado(1.25, duas=True),
    "montante": montante_desenho,
    # armaduras
    "acolchoada": lambda: armadura("tecido", "costura", cor_detalhe="couro"),
    "couro": lambda: armadura("couro", "costura", cor_detalhe="couro_preto"),
    "couro_batido": lambda: armadura("couro", "rebites"),
    "couro_batido_ajustado": lambda: armadura("couro", "rebites", gola="ouro"),
    "gibao_peles": lambda: armadura("pele", "pelos", cor_detalhe="tecido"),
    "couraca": lambda: armadura("couro_preto", "placa"),
    "brunea": lambda: armadura("couro", "escamas", pesada=True),
    "cota_malha": lambda: armadura("aco_escuro", "aneis", pesada=True),
    "loriga": lambda: armadura("aco_escuro", "faixas", pesada=True),
    "meia_armadura": lambda: armadura("aco_escuro", "placa", pesada=True),
    "armadura_completa": lambda: armadura("aco", "placa", gola="ouro", pesada=True, cor_detalhe="branco"),
    # escudos
    "escudo_leve": lambda: escudo(False),
    "escudo_pesado": lambda: escudo(True),
}

VAZIOS = {
    "elmo": elmo,
    "peitoral": lambda: armadura("couro"),
    "luvas": luvas,
    "calcas": calcas,
    "pes": botas,
    "uma_mao": lambda: espada(1.0, 5),
    "duas_maos": montante_desenho,
    "escudo": lambda: escudo(True),
}


def silhueta(img):
    """Ícone de espaço vazio: silhueta cinza-azulada dentro de moldura do menu."""
    fundo = Image.new("RGBA", (T, T), (32, 41, 56, 255))  # CARD #202938
    d = ImageDraw.Draw(fundo)
    d.rounded_rectangle([1, 1, T - 2, T - 2], 6, outline=(59, 74, 93, 255))  # LINE #3b4a5d
    for cx, cy in ((3, 3), (T - 4, 3), (3, T - 4), (T - 4, T - 4)):
        d.point((cx, cy), fill=(237, 189, 129, 255))  # ACCENT
    a = img.split()[3]
    pequeno = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    cor = Image.new("RGBA", (T, T), (59, 74, 93, 255))
    pequeno.paste(cor, mask=a)
    pequeno = pequeno.resize((36, 36), Image.NEAREST)
    fundo.alpha_composite(pequeno, (6, 6))
    return fundo


def main():
    os.makedirs(OUT, exist_ok=True)
    for nome, fn in ITENS.items():
        fn().render().save(os.path.join(OUT, nome + ".png"))
    for slot, fn in VAZIOS.items():
        silhueta(fn().render()).save(os.path.join(OUT, "vazio_" + slot + ".png"))
    print("ícones:", len(ITENS), "itens +", len(VAZIOS), "espaços vazios em", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
