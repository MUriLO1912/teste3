// Script do LibreSprite que desenha o goblin (sprite sheet 320x32, 10 quadros de 32x32).
// Rodar (a imagem aberta tem que ter 320x32 e estar transparente):
//   libresprite.exe -b vazio_320x32.png --script goblin_desenho.js --save-as goblin.ase
// Quadros: 0-1 parado | 2-5 andar | 6 preparar | 7-8 bote | 9 atordoado

const col = app.pixelColor;
const img = app.activeSprite.layer(0).cel(0).image;
const TAM = 32;

// ----------------------------- paleta
const PALETA = {
    "o": [29, 36, 24],    // contorno
    "G": [95, 168, 58],   // pele
    "g": [63, 122, 42],   // pele sombra
    "L": [143, 209, 90],  // pele luz
    "E": [255, 214, 58],  // olho
    "P": [20, 20, 20],    // pupila
    "T": [240, 236, 208], // dentes
    "B": [122, 74, 38],   // roupa
    "b": [85, 49, 26],    // roupa sombra
    "W": [58, 36, 20],    // cinto
    "K": [217, 177, 59],  // fivela / estrela
    "D": [201, 209, 217], // lâmina
    "d": [107, 74, 42],   // cabo
    "F": [60, 40, 25],    // pé
};

// ----------------------------- partes desenhadas à mão (olhando para a direita)
const CABECA = [
    "....oooooo......",
    "...oGGLLGGo.....",
    "..oGGLGGGGGo....",
    "oooGGGGGGGGGo...",
    "oLLoGGGGGoooGo..",
    ".oLLGGGGoEEPGo..",
    "..ooGGGGGGGGGGo.",
    "....oGGGGGGgGGGo",
    "....oGGGGGooggo.",
    "....ogGGGoTTToo.",
    ".....ogGGGooo...",
    "......ooooo.....",
];

const CORPO = [
    "..oooooo..",
    ".oBBBBBBo.",
    "oBBBbBBBBo",
    "oBBbBBBBBo",
    "oWWWWKWWWo",
    "obBBBBBBbo",
    "obBbBBBBbo",
    ".oooooooo.",
];

// ----------------------------- funções de desenho
let quadro = 0; // quadro atual (cada um começa em x = quadro * 32)

function px(x, y, letra) {
    if (x < 0 || y < 0 || x >= TAM || y >= TAM) return; // não vaza pro quadro do lado
    const c = PALETA[letra];
    if (!c) return;
    img.putPixel(quadro * TAM + x, y, col.rgba(c[0], c[1], c[2], 255));
}

function carimbo(grade, x0, y0) {
    for (let y = 0; y < grade.length; y++)
        for (let x = 0; x < grade[y].length; x++)
            if (grade[y][x] !== ".") px(x0 + x, y0 + y, grade[y][x]);
}

function linha(x0, y0, x1, y1, f) {
    const passos = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
    for (let i = 0; i <= passos; i++)
        f(Math.round(x0 + (x1 - x0) * i / passos), Math.round(y0 + (y1 - y0) * i / passos));
}

// braço fino: contorno 3x3 e pele no meio, mão 2x2 na ponta
function braco(sx, sy, hx, hy, pele) {
    linha(sx, sy, hx, hy, (x, y) => { for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) px(x + a, y + b, "o"); });
    for (let a = -1; a <= 2; a++) for (let b = -1; b <= 2; b++) px(hx + a, hy + b, "o");
    linha(sx, sy, hx, hy, (x, y) => px(x, y, pele));
    px(hx, hy, pele); px(hx + 1, hy, pele); px(hx, hy + 1, pele); px(hx + 1, hy + 1, pele);
}

// adaga: "direita" ou "cima", saindo da mão
function adaga(hx, hy, dir) {
    if (dir === "direita") {
        px(hx - 1, hy, "d");
        for (let b = -2; b <= 2; b++) px(hx + 2, hy + b, "o");           // guarda
        for (let i = 3; i <= 7; i++) { px(hx + i, hy - 1, "o"); px(hx + i, hy, "D"); px(hx + i, hy + 1, "o"); }
        px(hx + 8, hy, "o");                                               // ponta
    } else {
        px(hx, hy + 2, "d"); px(hx + 1, hy + 2, "d");
        for (let a = -2; a <= 3; a++) px(hx + a, hy - 1, "o");           // guarda
        for (let i = 2; i <= 6; i++) { px(hx - 1, hy - i, "o"); px(hx, hy - i, "D"); px(hx + 1, hy - i, "D"); px(hx + 2, hy - i, "o"); }
        px(hx, hy - 7, "o"); px(hx + 1, hy - 7, "o");
    }
}

// perna: canela de 2px + pé virado pra frente, encostando no chão (y 31) menos o "levantar"
function perna(x, yTopo, levantar, pele) {
    const pe = 30 - levantar;
    for (let y = yTopo; y < pe; y++) { px(x, y, "o"); px(x + 1, y, pele); px(x + 2, y, "g"); px(x + 3, y, "o"); }
    px(x, pe, "o"); px(x + 1, pe, "F"); px(x + 2, pe, "F"); px(x + 3, pe, "F"); px(x + 4, pe, "o");
    for (let a = 0; a <= 4; a++) px(x + a, pe + 1, "o");
}

// monta um goblin inteiro
// q = { y: quanto o corpo desce, cx: desloca corpo, hx: desloca cabeça,
//       pt/pf: x das pernas de trás/frente, lt/lf: levantar pé, mf/mt: mão da frente/trás, adaga, tonto }
function goblin(q) {
    const topo = 20 + q.y;            // topo do corpo
    const cx = 10 + (q.cx || 0);
    const pernaTopo = topo + 8;

    braco(cx + 1, topo + 1, q.mt[0], q.mt[1], "g");          // braço de trás (sombra)
    perna(q.pt, pernaTopo, q.lt || 0, "g");                   // perna de trás
    carimbo(CORPO, cx, topo);
    perna(q.pf, pernaTopo, q.lf || 0, "G");                   // perna da frente
    carimbo(CABECA, 8 + (q.hx || 0), topo - 11);

    if (q.tonto) {                                            // olho em X + estrelinhas
        const hx = 8 + (q.hx || 0), hy = topo - 11;
        px(hx + 9, hy + 4, "P"); px(hx + 10, hy + 4, "G"); px(hx + 11, hy + 4, "P");
        px(hx + 9, hy + 5, "G"); px(hx + 10, hy + 5, "P"); px(hx + 11, hy + 5, "G");
        px(hx + 9, hy + 6, "P"); px(hx + 11, hy + 6, "P");
        for (const [sx, sy] of q.estrelas) { px(sx, sy, "K"); px(sx - 1, sy, "E"); px(sx + 1, sy, "E"); px(sx, sy - 1, "E"); px(sx, sy + 1, "E"); }
    }

    braco(cx + 8, topo + 1, q.mf[0], q.mf[1], "G");          // braço da frente
    adaga(q.mf[0], q.mf[1], q.adaga);
}

// ----------------------------- quadros
const QUADROS = [
    // parado
    { y: 0, pt: 11, pf: 15, mf: [20, 25], mt: [8, 25], adaga: "direita" },
    { y: 1, pt: 11, pf: 15, mf: [20, 26], mt: [8, 26], adaga: "direita" },
    // andar
    { y: 0, pt: 9, pf: 17, mf: [19, 25], mt: [10, 26], adaga: "direita" },
    { y: -1, pt: 12, pf: 14, lt: 1, mf: [20, 24], mt: [8, 24], adaga: "direita" },
    { y: 0, pt: 17, pf: 9, mf: [22, 23], mt: [7, 25], adaga: "direita" },
    { y: -1, pt: 14, pf: 12, lf: 1, mf: [20, 24], mt: [8, 24], adaga: "direita" },
    // preparar (agachado, adaga levantada)
    { y: 2, hx: -1, pt: 9, pf: 17, mf: [21, 15], mt: [9, 27], adaga: "cima" },
    // bote (estocada pra frente)
    { y: 1, cx: 2, hx: 3, pt: 10, pf: 19, mf: [23, 22], mt: [10, 24], adaga: "direita" },
    { y: 0, cx: 2, hx: 3, pt: 9, pf: 20, mf: [23, 21], mt: [10, 22], adaga: "direita" },
    // atordoado
    { y: 1, pt: 11, pf: 15, mf: [19, 27], mt: [9, 27], adaga: "direita", tonto: true, estrelas: [[11, 6], [21, 4]] },
];

for (let i = 0; i < QUADROS.length; i++) {
    quadro = i;
    goblin(QUADROS[i]);
}
console.log("goblin desenhado: " + QUADROS.length + " quadros");
