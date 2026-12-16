/* Il Engine — módulo gerado por Bend 2.0.40; NÃO edite à mão. */
/* O runtime do Bend neste arquivo é Apache-2.0; ver TERCEIROS.md e LICENSES/Bend-Apache-2.0.txt. */
function word_to_u32(w) {
  let x = 0;
  for (let i = 0; w.$ === "WCon"; i++) {
    x |= Number(w.head) << i;
    w = w.tail;
  }
  return x >>> 0;
}

function u32_to_word(x) {
  let w = {$: "WNil"};
  for (let i = 31; i >= 0; i--) {
    w = {$: "WCon", head: ((x >>> i) & 1) === 1, tail: w};
  }
  return w;
}

function cmp_new(a, b) {
  return {$: a < b ? "LT" : a === b ? "EQ" : "GT"};
}

function tup_new(a, b) {
  return {$: "Tuple", fst: a, snd: b};
}

function nat_divmod(a, b) {
  return tup_new(b && Math.trunc(a / b), b ? a % b : a);
}

function nat_chk(n) {
  if (n > 281474976710655) {
    throw "bend: a Nat past the largest immediate 2^48-1";
  }
  return n;
}

function nat_in(n) {
  if (!Number.isInteger(n) || n < 0 || n > 2 ** 53) {
    throw "bend: expected a Nat host number: an integer from 0 to 2^53";
  }
  return n;
}

function f32_show(x) {
  let s = "nan";
  for (let p = 1; x === x && p <= 9 && f32_round(s) !== x; p += 1) {
    s = String(Number(x.toExponential(p - 1)));
  }
  return (Object.is(x, -0) ? "-0" : s).replace("Infinity", "inf");
}

function f32_bits(x) {
  return new Uint32Array(new Float32Array([x]).buffer)[0];
}

function f32_from_bits(u) {
  return new Float32Array(new Uint32Array([u]).buffer)[0];
}

function f32_read(s) {
  const re = /^[\t\n\v\f\r ]*[+-]?((\d+(?:\.\d*)?|\.\d+)(e[+-]?\d+)?|inf(inity)?|nan)$/i;
  return re.test(s) ? {$: "Some", value: f32_round(
    s.replace(/inf\w*/i, "Infinity"))} : {$: "None"};
}

const f32_round = function f32_round(s) {
  const d = Number(s);
  const a = Math.abs(d);
  const f = Math.fround(a);
  const g = 2 * a - Math.min(f, 2 ** 128);
  if (g === f || Math.fround(g) !== g || g === Infinity) {
    return Math.sign(d) * f;
  }
  let k = 0;
  while (a * 2 ** k % 1 !== 0) {
    k += 1;
  }
  const [, i, r, e] = /(\d*)\.?(\d*)(?:e([+-]?\d+))?$/i.exec(s);
  const n = Number(e ?? 0) - r.length;
  const x = BigInt(i + r) * 2n ** BigInt(k) * 10n ** BigInt(Math.max(n, 0));
  const y = BigInt(a * 2 ** k) * 10n ** BigInt(Math.max(-n, 0));
  return Math.sign(d) * (x === y || x > y !== g > f ? f : g);
};

const char_new = function char_new(c) {
  return c < 55296 || c >= 57344 && c <= 1114111 ? String.fromCodePoint(c) : String.fromCharCode(56320, c >>> 22, c >>> 11 & 2047, c & 2047);
};

function char_len(s, at = 0) {
  return s[at] === "\uDC00" ? 4 : s.codePointAt(at) > 0xFFFF ? 2 : 1;
}

function char_code(s) {
  return s.length < 4 ? s.codePointAt(0)
    : (s.charCodeAt(1) << 22 | s.charCodeAt(2) << 11 | s.charCodeAt(3)) >>> 0;
}

function string_contains(s, p) {
  // A match starts at a Char, not inside a packed U32 code.
  for (let at = 0; at <= s.length; at += char_len(s, at)) {
    if (s.startsWith(p, at)) {
      return true;
    }
  }
  return false;
}

function str_out(s) {
  return s.replace(/\uDC00[^]{3}/gu, "\uFFFD");
}

function str_in(s) {
  return s.replace(/\p{Cs}/gu, "\uFFFD");
}

// Array
// =====

function array_new(d, v, lgs) {
  if (d > 31 - lgs) {
    throw "bend: an array past the deepest block class 31 (depth + log2 words per cell)";
  }
  return Array(2 ** d).fill(v);
}

function array_node(a, b) {
  if (a.length !== b.length) {
    throw "bend: runtime fail-stop";
  }
  return a.concat(b);
}

function array_rmw(a, i, f) {
  const old = a[i %= a.length];
  a[i] = f(old);
  return tup_new(a, old);
}

// Run
// ===

function run_tail(f, x) {
  return {$: "$JMP", f: f.j?.f === f ? f.j : f, x};
}

function run_clo(j) {
  const f = (x) => run_loop(j(x));
  f.j = j;
  j.f = f;
  return f;
}

function run_loop(r) {
  while (r !== null && typeof r === "object" && r.$ === "$JMP") {
    r = r.f(r.x);
  }
  return r;
}

function run_lib(f, n) {
  return (...a) => a.length < n ? run_lib((...b) => f(...a, ...b), n - a.length)
    : run_loop(f(...a));
}

// Effect
// ======

const $0eff = Object.create(null);
const io_file_append = new Set();

function io_eff(k, run) {
  if (arguments.length > 2) {
    throw new Error("bend: " + k + " takes no need: an effect that waits parks itself");
  }
  if (k in $0eff) {
    throw new Error("bend: two effects register " + k);
  }
  $0eff[k] = run;
}
// Program
// =======

function $___nucleo_mundo_LARGURA_CEL() {
  return 32;
}

function $___nucleo_mundo_ALTURA_CEL() {
  return 24;
}

function $___nucleo_mundo_CELULA_PX() {
  return 32;
}

function $___nucleo_mundo_LARGURA_PX() {
  return 1024;
}

function $___nucleo_mundo_ALTURA_PX() {
  return 768;
}

function $___nucleo_mundo_COR_FUNDO() {
  return 922651;
}

function $___nucleo_mundo_COR_FOCO() {
  return 16777215;
}

function $___nucleo_mundo_tam(_bs_0) {
  if (_bs_0.$ === "Nil") {
    return 0;
  } else {
    const _t_0 = _bs_0["tail"];
    const _x_0 = $$___nucleo_mundo_tam(_t_0);
    return nat_chk(1 + _x_0);
  }
}

function $___nucleo_mundo_total(_m_0) {
  const _bolhas_0 = _m_0["bolhas"];
  return $___nucleo_mundo_tam(_bolhas_0);
}

function $___nucleo_mundo_subirSe(_pode_0, _v_0) {
  if (_pode_0) {
    return ((_v_0 - 1) >>> 0);
  } else {
    return _v_0;
  }
}

function $___nucleo_mundo_descerSe(_pode_0, _v_0) {
  if (_pode_0) {
    return ((_v_0 + 1) >>> 0);
  } else {
    return _v_0;
  }
}

function $___nucleo_mundo_Bolha_subir(_b_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  return {$: "Bolha", "id": _id_0, "x": _x_0, "y": $$___nucleo_mundo_subirSe((_y_0 > 0), _y_0), "l": _l_0, "a": _a_0, "cor": _cor_0};
}

function $___nucleo_mundo_Bolha_descer(_b_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  const _x_1 = ((_y_0 + _a_0) >>> 0);
  const _x_2 = $$___nucleo_mundo_ALTURA_CEL();
  return {$: "Bolha", "id": _id_0, "x": _x_0, "y": $$___nucleo_mundo_descerSe((_x_1 < _x_2), _y_0), "l": _l_0, "a": _a_0, "cor": _cor_0};
}

function $___nucleo_mundo_Bolha_paraEsquerda(_b_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  return {$: "Bolha", "id": _id_0, "x": $$___nucleo_mundo_subirSe((_x_0 > 0), _x_0), "y": _y_0, "l": _l_0, "a": _a_0, "cor": _cor_0};
}

function $___nucleo_mundo_Bolha_paraDireita(_b_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  const _x_1 = ((_x_0 + _l_0) >>> 0);
  const _x_2 = $$___nucleo_mundo_LARGURA_CEL();
  return {$: "Bolha", "id": _id_0, "x": $$___nucleo_mundo_descerSe((_x_1 < _x_2), _x_0), "y": _y_0, "l": _l_0, "a": _a_0, "cor": _cor_0};
}

function $___nucleo_mundo_Bolha_mover(_cmd_0, _b_0) {
  if (_cmd_0.$ === "Cima") {
    return $___nucleo_mundo_Bolha_subir(_b_0);
  } else if (_cmd_0.$ === "Baixo") {
    return $___nucleo_mundo_Bolha_descer(_b_0);
  } else if (_cmd_0.$ === "Esquerda") {
    return $___nucleo_mundo_Bolha_paraEsquerda(_b_0);
  } else if (_cmd_0.$ === "Direita") {
    return $___nucleo_mundo_Bolha_paraDireita(_b_0);
  } else {
    return _b_0;
  }
}

function $___nucleo_mundo_escolherBolha(_ativo_0, _cmd_0, _b_0) {
  if (_ativo_0) {
    return $___nucleo_mundo_Bolha_mover(_cmd_0, _b_0);
  } else {
    return _b_0;
  }
}

function $___nucleo_mundo_Bolha_moverSe(_foco_0, _cmd_0, _b_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  return $___nucleo_mundo_escolherBolha((_id_0 === _foco_0), _cmd_0, {$: "Bolha", "id": _id_0, "x": _x_0, "y": _y_0, "l": _l_0, "a": _a_0, "cor": _cor_0});
}

function $___nucleo_mundo_moverLista(_cmd_0, _foco_0, _bs_0) {
  if (_bs_0.$ === "Nil") {
    return {$: "Nil"};
  } else {
    const _h_0 = _bs_0["head"];
    const _t_0 = _bs_0["tail"];
    return {$: "Con", "head": $$___nucleo_mundo_Bolha_moverSe(_foco_0, _cmd_0, _h_0), "tail": $$___nucleo_mundo_moverLista(_cmd_0, _foco_0, _t_0)};
  }
}

function $___nucleo_mundo_escolher(_cond_0, _a_0, _b_0) {
  if (_cond_0) {
    return _a_0;
  } else {
    return _b_0;
  }
}

function $___nucleo_mundo_proximo(_id_0, _total_0) {
  const _p_0 = ((_id_0 + 1) >>> 0);
  return $___nucleo_mundo_escolher((_p_0 < _total_0), _p_0, 0);
}

function $___nucleo_mundo_aplicar(_m_0, _cmd_0) {
  const _bolhas_0 = _m_0["bolhas"];
  const _foco_0 = _m_0["foco"];
  const _ativo_0 = _m_0["ativo"];
  if (_cmd_0.$ === "Cima") {
    return {$: "Mundo", "bolhas": $$___nucleo_mundo_moverLista({$: "Cima"}, _foco_0, _bolhas_0), "foco": _foco_0, "ativo": _ativo_0};
  } else if (_cmd_0.$ === "Baixo") {
    return {$: "Mundo", "bolhas": $$___nucleo_mundo_moverLista({$: "Baixo"}, _foco_0, _bolhas_0), "foco": _foco_0, "ativo": _ativo_0};
  } else if (_cmd_0.$ === "Esquerda") {
    return {$: "Mundo", "bolhas": $$___nucleo_mundo_moverLista({$: "Esquerda"}, _foco_0, _bolhas_0), "foco": _foco_0, "ativo": _ativo_0};
  } else if (_cmd_0.$ === "Direita") {
    return {$: "Mundo", "bolhas": $$___nucleo_mundo_moverLista({$: "Direita"}, _foco_0, _bolhas_0), "foco": _foco_0, "ativo": _ativo_0};
  } else if (_cmd_0.$ === "Proxima") {
    const _x_0 = $$___nucleo_mundo_tam(_bolhas_0);
    return {$: "Mundo", "bolhas": _bolhas_0, "foco": $$___nucleo_mundo_proximo(_foco_0, (_x_0 >>>0)), "ativo": _ativo_0};
  } else if (_cmd_0.$ === "Sair") {
    return {$: "Mundo", "bolhas": _bolhas_0, "foco": _foco_0, "ativo": false};
  } else {
    return {$: "Mundo", "bolhas": _bolhas_0, "foco": _foco_0, "ativo": _ativo_0};
  }
}

function $___nucleo_mundo_comandoTecla(_down_0, _code_0) {
  if (_down_0) {
    if (_code_0 == 63232) {
      return {$: "Cima"};
    } else if (_code_0 == 32) {
      return {$: "Proxima"};
    } else if ((_code_0 & 7) == 0) {
      return {$: "Nada"};
    } else if (_code_0 == 100) {
      return {$: "Direita"};
    } else if ((_code_0 & 7) == 4) {
      return {$: "Nada"};
    } else if (_code_0 == 63234) {
      return {$: "Esquerda"};
    } else if ((_code_0 & 3) == 2) {
      return {$: "Nada"};
    } else if (_code_0 == 119) {
      return {$: "Cima"};
    } else if ((_code_0 & 7) == 7) {
      return {$: "Nada"};
    } else if (_code_0 == 115) {
      return {$: "Baixo"};
    } else if ((_code_0 & 31) == 19) {
      return {$: "Nada"};
    } else if (_code_0 == 63235) {
      return {$: "Direita"};
    } else if ((_code_0 & 31) == 3) {
      return {$: "Nada"};
    } else if (_code_0 == 27) {
      return {$: "Sair"};
    } else if ((_code_0 & 15) == 11) {
      return {$: "Nada"};
    } else if (_code_0 == 63233) {
      return {$: "Baixo"};
    } else if (_code_0 == 97) {
      return {$: "Esquerda"};
    } else if (_code_0 == 9) {
      return {$: "Proxima"};
    } else if (_code_0 == 25) {
      return {$: "Proxima"};
    } else {
      return {$: "Nada"};
    }
  } else {
    return {$: "Nada"};
  }
}

function $___nucleo_mundo_tecla(_m_0, _code_0, _down_0) {
  return $___nucleo_mundo_aplicar(_m_0, $$___nucleo_mundo_comandoTecla(_down_0, _code_0));
}

function $___nucleo_mundo_Bolha_contem(_b_0, _cx_0, _cy_0) {
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _x1_0 = ((_x_0 + _l_0) >>> 0);
  const _y1_0 = ((_y_0 + _a_0) >>> 0);
  return $Bool_and($$Bool_and((_x_0 <= _cx_0), (_cx_0 < _x1_0)), $$Bool_and((_y_0 <= _cy_0), (_cy_0 < _y1_0)));
}

function $___nucleo_mundo_escolherId(_cond_0, _a_0, _b_0) {
  if (_cond_0) {
    return _a_0;
  } else {
    return _b_0;
  }
}

function $___nucleo_mundo_idDoHit(_b_0, _cx_0, _cy_0, _atual_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  return $___nucleo_mundo_escolherId($$___nucleo_mundo_Bolha_contem({$: "Bolha", "id": _id_0, "x": _x_0, "y": _y_0, "l": _l_0, "a": _a_0, "cor": _cor_0}, _cx_0, _cy_0), _id_0, _atual_0);
}

function $___nucleo_mundo_acharFoco($0, $1, $2, $3) {
  for (;;) {
    {
      const _bs_0 = $0;
      const _cx_0 = $1;
      const _cy_0 = $2;
      const _atual_0 = $3;
      if (_bs_0.$ === "Nil") {
        return _atual_0;
      } else {
        const _h_0 = _bs_0["head"];
        const _t_0 = _bs_0["tail"];
        $0 = _t_0;
        $1 = _cx_0;
        $2 = _cy_0;
        $3 = $$___nucleo_mundo_idDoHit(_h_0, _cx_0, _cy_0, _atual_0);
        continue;
      }
    }
  }
}

function $___nucleo_mundo_cliqueOk(_ok_0, _m_0, _cx_0, _cy_0) {
  if (_ok_0) {
    const _bolhas_0 = _m_0["bolhas"];
    const _foco_0 = _m_0["foco"];
    const _ativo_0 = _m_0["ativo"];
    return {$: "Mundo", "bolhas": _bolhas_0, "foco": $$___nucleo_mundo_acharFoco(_bolhas_0, _cx_0, _cy_0, _foco_0), "ativo": _ativo_0};
  } else {
    return _m_0;
  }
}

function $___nucleo_mundo_clique(_m_0, _x_0, _y_0, _botao_0, _down_0) {
  const _ok_0 = $$Bool_and((_botao_0 === 0), _down_0);
  const _x_1 = $$___nucleo_mundo_CELULA_PX();
  const _cx_0 = (_x_1 === 0 ? 0 : (_x_0 / _x_1) >>> 0);
  const _x_2 = $$___nucleo_mundo_CELULA_PX();
  const _cy_0 = (_x_2 === 0 ? 0 : (_y_0 / _x_2) >>> 0);
  return $___nucleo_mundo_cliqueOk(_ok_0, _m_0, _cx_0, _cy_0);
}

function $___nucleo_mundo_passoEvento(_m_0, _e_0) {
  if (_e_0.$ === "Key") {
    const _code_0 = _e_0["code"];
    const _down_0 = _e_0["down"];
    return $___nucleo_mundo_tecla(_m_0, _code_0, _down_0);
  } else if (_e_0.$ === "Press") {
    const _x_0 = _e_0["x"];
    const _y_0 = _e_0["y"];
    const _button_0 = _e_0["button"];
    const _down_1 = _e_0["down"];
    return $___nucleo_mundo_clique(_m_0, (_x_0 >= 1 && _x_0 < 4294967296 ? Math.floor(_x_0) : 0), (_y_0 >= 1 && _y_0 < 4294967296 ? Math.floor(_y_0) : 0), _button_0, _down_1);
  } else if (_e_0.$ === "Close") {
    return $___nucleo_mundo_aplicar(_m_0, {$: "Sair"});
  } else {
    return _m_0;
  }
}

function $___nucleo_mundo_passoEventos($0, $1) {
  for (;;) {
    {
      const _eventos_0 = $0;
      const _m_0 = $1;
      if (_eventos_0.$ === "Nil") {
        return _m_0;
      } else {
        const _e_0 = _eventos_0["head"];
        const _rest_0 = _eventos_0["tail"];
        $0 = _rest_0;
        $1 = $$___nucleo_mundo_passoEvento(_m_0, _e_0);
        continue;
      }
    }
  }
}

function $___nucleo_mundo_eventosDados(_eventos_0) {
  if (_eventos_0.$ === "Nil") {
    return {$: "Nil"};
  } else {
    const _e_0 = _eventos_0["head"];
    const _rest_0 = _eventos_0["tail"];
    return {$: "Con", "head": _e_0, "tail": $$___nucleo_mundo_eventosDados(_rest_0)};
  }
}

function $___nucleo_mundo_passo(_m_0, _eventos_0) {
  return $___nucleo_mundo_passoEventos(_eventos_0, _m_0);
}

function $___nucleo_mundo_Bolha_nova(_id_0) {
  const _x_0 = (2 === 0 ? _id_0 : _id_0 % 2);
  const _l_0 = ((1 + _x_0) >>> 0);
  const _x_1 = (2 === 0 ? 0 : (_id_0 / 2) >>> 0);
  const _x_2 = (2 === 0 ? _x_1 : _x_1 % 2);
  const _a_0 = ((1 + _x_2) >>> 0);
  const _x_3 = (Math.imul(_id_0, 53) >>> 0);
  const _x_4 = ((_x_3 + 35) >>> 0);
  const _bloco_0 = (192 === 0 ? _x_4 : _x_4 % 192);
  const _coluna_0 = (16 === 0 ? _bloco_0 : _bloco_0 % 16);
  const _linha_0 = (16 === 0 ? 0 : (_bloco_0 / 16) >>> 0);
  const _x_5 = (7 === 0 ? 0 : (_id_0 / 7) >>> 0);
  const _x_6 = ((3 - _l_0) >>> 0);
  const _ox_0 = (_x_6 === 0 ? _x_5 : _x_5 % _x_6);
  const _x_7 = (13 === 0 ? 0 : (_id_0 / 13) >>> 0);
  const _x_8 = ((3 - _a_0) >>> 0);
  const _oy_0 = (_x_8 === 0 ? _x_7 : _x_7 % _x_8);
  const _x_9 = (Math.imul(_coluna_0, 2) >>> 0);
  const _x_10 = ((_x_9 + _ox_0) >>> 0);
  const _x_11 = (Math.imul(_linha_0, 2) >>> 0);
  const _y_0 = ((_x_11 + _oy_0) >>> 0);
  const _x_12 = (Math.imul(_id_0, 67) >>> 0);
  const _x_13 = (144 === 0 ? _x_12 : _x_12 % 144);
  const _r_0 = ((80 + _x_13) >>> 0);
  const _x_14 = (Math.imul(_id_0, 131) >>> 0);
  const _x_15 = (144 === 0 ? _x_14 : _x_14 % 144);
  const _g_0 = ((80 + _x_15) >>> 0);
  const _x_16 = (Math.imul(_id_0, 197) >>> 0);
  const _x_17 = (144 === 0 ? _x_16 : _x_16 % 144);
  const _b_0 = ((80 + _x_17) >>> 0);
  const _x_18 = (16 >= 32 ? 0 : (_r_0 << 16) >>> 0);
  const _x_19 = (8 >= 32 ? 0 : (_g_0 << 8) >>> 0);
  const _x_20 = ((_x_18 | _x_19) >>> 0);
  const _cor_0 = ((_x_20 | _b_0) >>> 0);
  return {$: "Bolha", "id": _id_0, "x": _x_10, "y": _y_0, "l": _l_0, "a": _a_0, "cor": _cor_0};
}

function $___nucleo_mundo_gerar(_n_0, _id_0) {
  if (_n_0 == 0) {
    return {$: "Nil"};
  } else {
    const _p_0 = (_n_0 - 1);
    return {$: "Con", "head": $$___nucleo_mundo_Bolha_nova(_id_0), "tail": $$___nucleo_mundo_gerar(_p_0, ((_id_0 + 1) >>> 0))};
  }
}

function $___nucleo_mundo_iniciar(_n_0) {
  return {$: "Mundo", "bolhas": $$___nucleo_mundo_gerar(_n_0, 0), "foco": 0, "ativo": true};
}

function $___nucleo_mundo_corDaBolha(_ativa_0, _cor_0) {
  if (_ativa_0) {
    return $___nucleo_mundo_COR_FOCO();
  } else {
    return _cor_0;
  }
}

function $___nucleo_mundo_Bolha_pintura(_foco_0, _b_0) {
  const _id_0 = _b_0["id"];
  const _x_0 = _b_0["x"];
  const _y_0 = _b_0["y"];
  const _l_0 = _b_0["l"];
  const _a_0 = _b_0["a"];
  const _cor_0 = _b_0["cor"];
  return {$: "Pintura", "x": _x_0, "y": _y_0, "l": _l_0, "a": _a_0, "cor": $$___nucleo_mundo_corDaBolha((_id_0 === _foco_0), _cor_0)};
}

function $___nucleo_mundo_pinturasLista(_foco_0, _bs_0) {
  if (_bs_0.$ === "Nil") {
    return {$: "Nil"};
  } else {
    const _h_0 = _bs_0["head"];
    const _t_0 = _bs_0["tail"];
    return {$: "Con", "head": $$___nucleo_mundo_Bolha_pintura(_foco_0, _h_0), "tail": $$___nucleo_mundo_pinturasLista(_foco_0, _t_0)};
  }
}

function $___nucleo_mundo_pinturas(_m_0) {
  const _bolhas_0 = _m_0["bolhas"];
  const _foco_0 = _m_0["foco"];
  return $___nucleo_mundo_pinturasLista(_foco_0, _bolhas_0);
}

function $___nucleo_descricao_Retangulo_dePintura(_p_0) {
  const _x_0 = _p_0["x"];
  const _y_0 = _p_0["y"];
  const _l_0 = _p_0["l"];
  const _a_0 = _p_0["a"];
  const _cor_0 = _p_0["cor"];
  const _k_0 = $$___nucleo_mundo_CELULA_PX();
  return {$: "Retangulo", "x": (Math.imul(_x_0, _k_0) >>> 0), "y": (Math.imul(_y_0, _k_0) >>> 0), "l": (Math.imul(_l_0, _k_0) >>> 0), "a": (Math.imul(_a_0, _k_0) >>> 0), "cor": _cor_0};
}

function $___nucleo_descricao_retangulos(_ps_0) {
  if (_ps_0.$ === "Nil") {
    return {$: "Nil"};
  } else {
    const _p_0 = _ps_0["head"];
    const _t_0 = _ps_0["tail"];
    return {$: "Con", "head": $$___nucleo_descricao_Retangulo_dePintura(_p_0), "tail": $$___nucleo_descricao_retangulos(_t_0)};
  }
}

function $___nucleo_descricao_descreverDePinturas(_ps_0, _total_0, _foco_0, _ativo_0) {
  return {$: "Descricao", "largura": $$___nucleo_mundo_LARGURA_PX(), "altura": $$___nucleo_mundo_ALTURA_PX(), "fundo": $$___nucleo_mundo_COR_FUNDO(), "retangulos": $$___nucleo_descricao_retangulos(_ps_0), "total": _total_0, "foco": _foco_0, "ativo": _ativo_0};
}

function $___nucleo_descricao_descrever(_m_0) {
  const _bolhas_0 = _m_0["bolhas"];
  const _foco_0 = _m_0["foco"];
  const _ativo_0 = _m_0["ativo"];
  const _ps_0 = $$___nucleo_mundo_pinturasLista(_foco_0, _bolhas_0);
  return $___nucleo_descricao_descreverDePinturas(_ps_0, $$___nucleo_mundo_tam(_bolhas_0), _foco_0, _ativo_0);
}

function $iniciar() {
  return $___nucleo_mundo_iniciar(100);
}

function $teclar(_m_0, _code_0, _down_0) {
  return $___nucleo_mundo_tecla(_m_0, _code_0, _down_0);
}

function $clicar(_m_0, _x_0, _y_0, _botao_0, _down_0) {
  return $___nucleo_mundo_clique(_m_0, _x_0, _y_0, _botao_0, _down_0);
}

function $descrever(_m_0) {
  return $___nucleo_descricao_descrever(_m_0);
}

function $Bool_and(_a_0, _b_0) {
  if (!_a_0) {
    return false;
  } else {
    return _b_0;
  }
}

const $$___nucleo_mundo_tam = $___nucleo_mundo_tam;
const $$___nucleo_mundo_subirSe = $___nucleo_mundo_subirSe;
const $$___nucleo_mundo_ALTURA_CEL = $___nucleo_mundo_ALTURA_CEL;
const $$___nucleo_mundo_descerSe = $___nucleo_mundo_descerSe;
const $$___nucleo_mundo_LARGURA_CEL = $___nucleo_mundo_LARGURA_CEL;
const $$___nucleo_mundo_Bolha_moverSe = $___nucleo_mundo_Bolha_moverSe;
const $$___nucleo_mundo_moverLista = $___nucleo_mundo_moverLista;
const $$___nucleo_mundo_proximo = $___nucleo_mundo_proximo;
const $$___nucleo_mundo_comandoTecla = $___nucleo_mundo_comandoTecla;
const $$Bool_and = $Bool_and;
const $$___nucleo_mundo_Bolha_contem = $___nucleo_mundo_Bolha_contem;
const $$___nucleo_mundo_idDoHit = $___nucleo_mundo_idDoHit;
const $$___nucleo_mundo_acharFoco = $___nucleo_mundo_acharFoco;
const $$___nucleo_mundo_CELULA_PX = $___nucleo_mundo_CELULA_PX;
const $$___nucleo_mundo_passoEvento = $___nucleo_mundo_passoEvento;
const $$___nucleo_mundo_eventosDados = $___nucleo_mundo_eventosDados;
const $$___nucleo_mundo_Bolha_nova = $___nucleo_mundo_Bolha_nova;
const $$___nucleo_mundo_gerar = $___nucleo_mundo_gerar;
const $$___nucleo_mundo_corDaBolha = $___nucleo_mundo_corDaBolha;
const $$___nucleo_mundo_Bolha_pintura = $___nucleo_mundo_Bolha_pintura;
const $$___nucleo_mundo_pinturasLista = $___nucleo_mundo_pinturasLista;
const $$___nucleo_descricao_Retangulo_dePintura = $___nucleo_descricao_Retangulo_dePintura;
const $$___nucleo_descricao_retangulos = $___nucleo_descricao_retangulos;
const $$___nucleo_mundo_LARGURA_PX = $___nucleo_mundo_LARGURA_PX;
const $$___nucleo_mundo_ALTURA_PX = $___nucleo_mundo_ALTURA_PX;
const $$___nucleo_mundo_COR_FUNDO = $___nucleo_mundo_COR_FUNDO;export default {
  "../nucleo/mundo:LARGURA_CEL": run_lib(() => run_loop($___nucleo_mundo_LARGURA_CEL()), 0),
  "../nucleo/mundo:ALTURA_CEL": run_lib(() => run_loop($___nucleo_mundo_ALTURA_CEL()), 0),
  "../nucleo/mundo:CELULA_PX": run_lib(() => run_loop($___nucleo_mundo_CELULA_PX()), 0),
  "../nucleo/mundo:LARGURA_PX": run_lib(() => run_loop($___nucleo_mundo_LARGURA_PX()), 0),
  "../nucleo/mundo:ALTURA_PX": run_lib(() => run_loop($___nucleo_mundo_ALTURA_PX()), 0),
  "../nucleo/mundo:COR_FUNDO": run_lib(() => run_loop($___nucleo_mundo_COR_FUNDO()), 0),
  "../nucleo/mundo:COR_FOCO": run_lib(() => run_loop($___nucleo_mundo_COR_FOCO()), 0),
  "../nucleo/mundo:tam": run_lib((a0) => run_loop($___nucleo_mundo_tam(a0)), 1),
  "../nucleo/mundo:total": run_lib((a0) => run_loop($___nucleo_mundo_total(a0)), 1),
  "../nucleo/mundo:subirSe": run_lib((a0,a1) => run_loop($___nucleo_mundo_subirSe(a0,a1)), 2),
  "../nucleo/mundo:descerSe": run_lib((a0,a1) => run_loop($___nucleo_mundo_descerSe(a0,a1)), 2),
  "../nucleo/mundo:Bolha.subir": run_lib((a0) => run_loop($___nucleo_mundo_Bolha_subir(a0)), 1),
  "../nucleo/mundo:Bolha.descer": run_lib((a0) => run_loop($___nucleo_mundo_Bolha_descer(a0)), 1),
  "../nucleo/mundo:Bolha.paraEsquerda": run_lib((a0) => run_loop($___nucleo_mundo_Bolha_paraEsquerda(a0)), 1),
  "../nucleo/mundo:Bolha.paraDireita": run_lib((a0) => run_loop($___nucleo_mundo_Bolha_paraDireita(a0)), 1),
  "../nucleo/mundo:Bolha.mover": run_lib((a0,a1) => run_loop($___nucleo_mundo_Bolha_mover(a0,a1)), 2),
  "../nucleo/mundo:escolherBolha": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_escolherBolha(a0,a1,a2)), 3),
  "../nucleo/mundo:Bolha.moverSe": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_Bolha_moverSe(a0,a1,a2)), 3),
  "../nucleo/mundo:moverLista": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_moverLista(a0,a1,a2)), 3),
  "../nucleo/mundo:escolher": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_escolher(a0,a1,a2)), 3),
  "../nucleo/mundo:proximo": run_lib((a0,a1) => run_loop($___nucleo_mundo_proximo(a0,a1)), 2),
  "../nucleo/mundo:aplicar": run_lib((a0,a1) => run_loop($___nucleo_mundo_aplicar(a0,a1)), 2),
  "../nucleo/mundo:comandoTecla": run_lib((a0,a1) => run_loop($___nucleo_mundo_comandoTecla(a0,a1)), 2),
  "../nucleo/mundo:tecla": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_tecla(a0,a1,a2)), 3),
  "../nucleo/mundo:Bolha.contem": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_Bolha_contem(a0,a1,a2)), 3),
  "../nucleo/mundo:escolherId": run_lib((a0,a1,a2) => run_loop($___nucleo_mundo_escolherId(a0,a1,a2)), 3),
  "../nucleo/mundo:idDoHit": run_lib((a0,a1,a2,a3) => run_loop($___nucleo_mundo_idDoHit(a0,a1,a2,a3)), 4),
  "../nucleo/mundo:acharFoco": run_lib((a0,a1,a2,a3) => run_loop($___nucleo_mundo_acharFoco(a0,a1,a2,a3)), 4),
  "../nucleo/mundo:cliqueOk": run_lib((a0,a1,a2,a3) => run_loop($___nucleo_mundo_cliqueOk(a0,a1,a2,a3)), 4),
  "../nucleo/mundo:clique": run_lib((a0,a1,a2,a3,a4) => run_loop($___nucleo_mundo_clique(a0,a1,a2,a3,a4)), 5),
  "../nucleo/mundo:passoEvento": run_lib((a0,a1) => run_loop($___nucleo_mundo_passoEvento(a0,a1)), 2),
  "../nucleo/mundo:passoEventos": run_lib((a0,a1) => run_loop($___nucleo_mundo_passoEventos(a0,a1)), 2),
  "../nucleo/mundo:eventosDados": run_lib((a0) => run_loop($___nucleo_mundo_eventosDados(a0)), 1),
  "../nucleo/mundo:passo": run_lib((a0,a1) => run_loop($___nucleo_mundo_passo(a0,a1)), 2),
  "../nucleo/mundo:Bolha.nova": run_lib((a0) => run_loop($___nucleo_mundo_Bolha_nova(a0)), 1),
  "../nucleo/mundo:gerar": run_lib((a0,a1) => run_loop($___nucleo_mundo_gerar(nat_in(a0),a1)), 2),
  "../nucleo/mundo:iniciar": run_lib((a0) => run_loop($___nucleo_mundo_iniciar(nat_in(a0))), 1),
  "../nucleo/mundo:corDaBolha": run_lib((a0,a1) => run_loop($___nucleo_mundo_corDaBolha(a0,a1)), 2),
  "../nucleo/mundo:Bolha.pintura": run_lib((a0,a1) => run_loop($___nucleo_mundo_Bolha_pintura(a0,a1)), 2),
  "../nucleo/mundo:pinturasLista": run_lib((a0,a1) => run_loop($___nucleo_mundo_pinturasLista(a0,a1)), 2),
  "../nucleo/mundo:pinturas": run_lib((a0) => run_loop($___nucleo_mundo_pinturas(a0)), 1),
  "../nucleo/descricao:Retangulo.dePintura": run_lib((a0) => run_loop($___nucleo_descricao_Retangulo_dePintura(a0)), 1),
  "../nucleo/descricao:retangulos": run_lib((a0) => run_loop($___nucleo_descricao_retangulos(a0)), 1),
  "../nucleo/descricao:descreverDePinturas": run_lib((a0,a1,a2,a3) => run_loop($___nucleo_descricao_descreverDePinturas(a0,nat_in(a1),a2,a3)), 4),
  "../nucleo/descricao:descrever": run_lib((a0) => run_loop($___nucleo_descricao_descrever(a0)), 1),
  "iniciar": run_lib(() => run_loop($iniciar()), 0),
  "teclar": run_lib((a0,a1,a2) => run_loop($teclar(a0,a1,a2)), 3),
  "clicar": run_lib((a0,a1,a2,a3,a4) => run_loop($clicar(a0,a1,a2,a3,a4)), 5),
  "descrever": run_lib((a0) => run_loop($descrever(a0)), 1),
};
