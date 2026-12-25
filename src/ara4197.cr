# Memories with Pets Caregiver (ARA 4197) - Daily-care assistant for memories with pets with a checklist, notes and warning signs
# Local-first Crystal agent: core + CLI + stdlib HTTP server on 127.0.0.1:41970.
# Educational only: does not replace a veterinarian; no diagnosis or treatment.
require "http/server"
require "json"

module Ara4197
  VERSION         = "0.1.0"
  PORT            = 41970
  NAME_EN         = "Memories with Pets Caregiver"
  NAME_PT         = "Cuidador de Memórias com Pets"
  NAME_ES         = "Cuidador de Recuerdos con Mascotas"
  DEFAULTS        = [30.0, 11.0, 3.0, 7.0]
  VARIANT_FACTORS = [0.85, 1.0, 1.2, 1.45, 0.7]

  # Pure core. a = planned total, b = already done, c = pace per period,
  # d = periods left, variant = pace factor index (0..4).
  # Returns [remaining, needed per period, projected total, progress %].
  def self.calculate(a : Float64, b : Float64, c : Float64, d : Float64, variant : Int32 = 1) : Array(Float64)
    raise ArgumentError.new("inputs must be >= 0") if [a, b, c, d].any? { |x| x < 0 }
    raise ArgumentError.new("variant must be 0..4") unless (0..4).includes?(variant)
    f = VARIANT_FACTORS[variant]
    remaining = [a - b, 0.0].max
    projected = b + c * f * d
    projected = [projected, a].min if a > 0
    [remaining, d > 0 ? remaining / d : 0.0, projected, a > 0 ? b / a * 100.0 : 0.0]
  end

  def self.demo : Array(Float64)
    calculate(DEFAULTS[0], DEFAULTS[1], DEFAULTS[2], DEFAULTS[3], 1)
  end

  def self.result_json(values : Array(Float64)) : String
    JSON.build do |json|
      json.object do
        json.field "agent", "ara4197"
        json.field "name", NAME_EN
        json.field "inputs", DEFAULTS
        json.field "result", values.map { |v| v.round(2) }
      end
    end
  end

  # Deterministic SVG bar chart of the projected total across the 5 paces.
  def self.grafico_svg : String
    values = (0..4).map { |v| calculate(DEFAULTS[0], DEFAULTS[1], DEFAULTS[2], DEFAULTS[3], v)[2] }
    max = values.max
    max = 1.0 if max <= 0
    bars = String.build do |io|
      values.each_with_index do |v, i|
        h = (v / max * 180).round(1)
        x = 60 + i * 110
        io << %(<rect x="#{x}" y="#{220 - h}" width="70" height="#{h}" rx="8" fill="#f0abfc"/>)
        io << %(<text x="#{x + 35}" y="245" fill="#e8edf2" font-size="15" text-anchor="middle">#{v.round(2)}</text>)
      end
    end
    <<-SVG
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 270" width="640" height="270">
    <rect width="640" height="270" fill="#0b0f14"/>
    <text x="60" y="36" fill="#f4f6f8" font-size="20" font-family="sans-serif">ARA 4197 - projected total by pace</text>
    #{bars}</svg>
    SVG
  end

  PAGE = <<-'HTML'
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Memories with Pets Caregiver · ARA 4197</title><style>
:root{--acc:#f0abfc;--bg:#0b0f14;--card:rgba(255,255,255,.055);--line:rgba(255,255,255,.14);--txt:#f4f6f8;--mut:#a7b3c0}
*{box-sizing:border-box}body{margin:0;font-family:system-ui,-apple-system,'Segoe UI',sans-serif;background:radial-gradient(900px 500px at 85% -10%,#f0abfc33,transparent),var(--bg);color:var(--txt);padding:22px}
.wrap{max-width:1120px;margin:0 auto}header,.panel,.hero,.notes{background:var(--card);border:1px solid var(--line);border-radius:26px;padding:24px;backdrop-filter:blur(10px)}
h1{margin:.2em 0;font-size:clamp(26px,4.5vw,44px);line-height:1.05}.tag{color:var(--mut);max-width:62ch}.pill{display:inline-block;border:1px solid var(--acc);color:var(--acc);border-radius:999px;padding:4px 12px;font-size:13px;font-weight:700;letter-spacing:.06em}
.langs{display:flex;gap:8px;flex-wrap:wrap;margin-top:14px}.langs button{background:transparent;color:var(--txt);border:1px solid var(--line);border-radius:999px;padding:7px 16px;cursor:pointer;font-weight:700}.langs button.on{background:var(--acc);color:#10131a;border-color:var(--acc)}
label{display:block;margin:14px 0;color:var(--mut);font-size:14px}input,select{width:100%;margin-top:6px;background:rgba(0,0,0,.35);border:1px solid var(--line);border-radius:14px;color:var(--txt);padding:12px;font-size:17px}
.big{font-size:clamp(44px,8vw,76px);font-weight:850;color:var(--acc);line-height:1}.stats{display:grid;gap:14px;margin-top:16px}.stat{background:rgba(0,0,0,.28);border:1px solid var(--line);border-radius:20px;padding:16px}.stat span{color:var(--mut);font-size:13px;display:block;min-height:2.4em}.stat strong{font-size:28px}
.bar{height:8px;background:rgba(255,255,255,.1);border-radius:99px;margin-top:10px;overflow:hidden}.bar i{display:block;height:100%;background:linear-gradient(90deg,var(--acc),#fff8);width:40%;transition:width .35s}
.notes li{margin:9px 0;color:var(--mut)}footer{color:var(--mut);text-align:center;padding:20px;font-size:14px}.motif{float:right;opacity:.95}
.wrap{display:grid;grid-template-columns:340px 1fr;gap:18px}header{grid-column:1/-1}.notes{grid-column:1/-1}.stats{grid-template-columns:repeat(2,1fr)}@media(max-width:820px){.wrap{grid-template-columns:1fr}.stats{grid-template-columns:repeat(2,1fr)}}
:focus-visible{outline:3px solid var(--acc);outline-offset:3px;border-radius:6px}
.skip{position:absolute;left:-9999px;top:0;background:var(--acc);color:#10131a;padding:12px 20px;border-radius:0 0 14px 0;font-weight:800;z-index:9}
.skip:focus{left:0}
@media (prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
</style></head><body><a class="skip" href="#tool" data-i18n="skip"></a><div class="wrap">
<header><div class="motif"><svg viewBox="0 0 120 120" width="110" height="110" role="img" aria-label="Memories with Pets motif"><rect x="18" y="24" width="84" height="72" rx="10" fill="none" stroke="#f0abfc" stroke-width="8"/><circle cx="42" cy="46" r="8" fill="#f0abfc"/><path d="M24 88 L50 60 L68 76 L82 64 L98 88Z" fill="#f0abfc"/></svg></div><span class="pill">ARA 4197 · CRYSTAL</span>
<h1 data-i18n="name"></h1><p class="tag" data-i18n="tag"></p>
<div class="langs"><button data-lang="en">EN</button><button data-lang="pt">PT</button><button data-lang="es">ES</button></div></header>
<main id="tool" style="display:contents"><section class="panel" aria-label="inputs"><label><span data-i18n="variant"></span><select id="variant"><option value="0" data-i18n="var0"></option><option value="1" data-i18n="var1"></option><option value="2" data-i18n="var2"></option><option value="3" data-i18n="var3"></option><option value="4" data-i18n="var4"></option></select></label><label><span data-i18n="in0"></span><input id="in0" type="number" step="any" min="0" value="30.0"></label><label><span data-i18n="in1"></span><input id="in1" type="number" step="any" min="0" value="11.0"></label><label><span data-i18n="in2"></span><input id="in2" type="number" step="any" min="0" value="3.0"></label><label><span data-i18n="in3"></span><input id="in3" type="number" step="any" min="0" value="7.0"></label></section>
<section class="hero"><span class="pill" data-i18n="result"></span><div class="big" id="big" aria-live="polite">–</div>
<div class="stats"><div class="stat"><span data-i18n="out0"></span><strong id="out0">–</strong><div class="bar"><i id="bar0"></i></div></div><div class="stat"><span data-i18n="out1"></span><strong id="out1">–</strong><div class="bar"><i id="bar1"></i></div></div><div class="stat"><span data-i18n="out2"></span><strong id="out2">–</strong><div class="bar"><i id="bar2"></i></div></div><div class="stat"><span data-i18n="out3"></span><strong id="out3">–</strong><div class="bar"><i id="bar3"></i></div></div></div></section>
<section class="notes"><h2 data-i18n="notes"></h2><ul><li data-i18n="note0"></li><li data-i18n="note1"></li><li data-i18n="note2"></li><li data-i18n="note3"></li></ul>
<p class="tag" data-i18n="a11y"></p><p class="tag"><strong data-i18n="limits"></strong></p><p><button type="button" id="expbtn" data-i18n="exp"></button> <label style="display:inline-block"><span data-i18n="imp"></span> <input type="file" id="impfile" accept="application/json" style="width:auto"></label></p><p class="tag"><span data-i18n="local"></span> · <span data-i18n="api"></span>: <code>/api/health</code> <code>/api/demo</code> <code>POST /api/calculate</code></p></section>
</main></div><footer>ARA 4197 · Memories with Pets · 127.0.0.1:41970</footer>
<script>
var I18N={"en": {"tag": "Daily-care assistant for memories with pets with a checklist, notes and warning signs", "calc": "Calculate", "variant": "Pace / variant", "result": "Result", "notes": "Care notes", "limits": "Educational, local-first tool: it does not replace a veterinarian and gives no diagnosis or treatment. Health decisions belong with your vet; in an emergency, seek veterinary care immediately.", "exp": "Export my data (JSON)", "imp": "Import data (JSON)", "skip": "Skip to the tool", "a11y": "This page is an example: measured accent contrast 10.9:1 on the background, full keyboard navigation, visible focus, alt text and reduced-motion support.", "local": "Local-first · no account · pet and guardian data never leave this device", "api": "API on this port", "name": "Memories with Pets Caregiver", "in0": "Checklist items", "out0": "Items still open", "note0": "Small daily checks catch change early: appetite, energy, water, litter or stool, and anything that looks different from your pet's normal.", "in1": "Checked today", "out1": "Needed per day", "note1": "Your photos and stories stay on this device: export a local backup you control, and only share memories publicly when you truly want to.", "in2": "Checks per day", "out2": "Projected checked", "note2": "Progress is information, not pressure: a slower week is data for the plan, never a failure of care.", "in3": "Days in this cycle", "out3": "Checked so far (%)", "note3": "Everything stays on this device: export a local JSON backup you control; nothing about your pet or you is sent anywhere.", "var0": "Gentle pace", "var1": "Base pace", "var2": "Focused pace", "var3": "Intensive pace", "var4": "Light week pace"}, "pt": {"tag": "Assistente de cuidado diário de memórias com pets com checklist, observações e sinais de atenção", "calc": "Calcular", "variant": "Ritmo / variante", "result": "Resultado", "notes": "Notas de cuidado", "limits": "Ferramenta educativa e local: não substitui o veterinário e não dá diagnóstico nem tratamento. Decisões de saúde são com o veterinário; numa emergência, procure atendimento veterinário imediatamente.", "exp": "Exportar meus dados (JSON)", "imp": "Importar dados (JSON)", "skip": "Pular para a ferramenta", "a11y": "Esta página é exemplo: contraste medido do destaque de 10.9:1 sobre o fundo, navegação completa por teclado, foco visível, textos alternativos e suporte a movimento reduzido.", "local": "Local e privado · sem conta · dados do pet e do tutor nunca saem deste aparelho", "api": "API nesta porta", "name": "Cuidador de Memórias com Pets", "in0": "Itens do checklist", "out0": "Itens ainda abertos", "note0": "Conferências diárias pequenas percebem mudança cedo: apetite, energia, água, caixa de areia ou fezes e tudo que fugir do normal do seu pet.", "in1": "Conferido hoje", "out1": "Necessário por dia", "note1": "Suas fotos e histórias ficam neste aparelho: exporte um backup local sob seu controle e só compartilhe memórias publicamente quando quiser de verdade.", "in2": "Conferências por dia", "out2": "Projeção de conferidos", "note2": "Progresso é informação, não pressão: uma semana mais lenta é dado para o plano, nunca falha de cuidado.", "in3": "Dias deste ciclo", "out3": "Conferido até aqui (%)", "note3": "Tudo fica neste aparelho: exporte um backup JSON local sob seu controle; nada sobre seu pet ou você é enviado a lugar nenhum.", "var0": "Ritmo gentil", "var1": "Ritmo base", "var2": "Ritmo focado", "var3": "Ritmo intensivo", "var4": "Ritmo de semana leve"}, "es": {"tag": "Asistente de cuidado diario de recuerdos con mascotas con lista, observaciones y señales de atención", "calc": "Calcular", "variant": "Ritmo / variante", "result": "Resultado", "notes": "Notas de cuidado", "limits": "Herramienta educativa y local: no sustituye al veterinario y no da diagnóstico ni tratamiento. Las decisiones de salud son con tu veterinario; en una emergencia, busca atención veterinaria de inmediato.", "exp": "Exportar mis datos (JSON)", "imp": "Importar datos (JSON)", "skip": "Saltar a la herramienta", "a11y": "Esta página es un ejemplo: contraste medido del acento de 10.9:1 sobre el fondo, navegación completa por teclado, foco visible, textos alternativos y soporte de movimiento reducido.", "local": "Local y privado · sin cuenta · los datos de la mascota y su tutor nunca salen de este dispositivo", "api": "API en este puerto", "name": "Cuidador de Recuerdos con Mascotas", "in0": "Ítems de la lista", "out0": "Ítems aún abiertos", "note0": "Revisiones diarias pequeñas detectan cambios temprano: apetito, energía, agua, arenero o heces y todo lo que se salga de lo normal de tu mascota.", "in1": "Revisado hoy", "out1": "Necesario por día", "note1": "Tus fotos e historias quedan en este dispositivo: exporta una copia local bajo tu control y comparte recuerdos en público solo cuando de verdad quieras.", "in2": "Revisiones por día", "out2": "Proyección de revisados", "note2": "El progreso es información, no presión: una semana más lenta es un dato para el plan, nunca una falla de cuidado.", "in3": "Días de este ciclo", "out3": "Revisado hasta aquí (%)", "note3": "Todo queda en este dispositivo: exporta una copia JSON local bajo tu control; nada sobre tu mascota o ti se envía a ningún lugar.", "var0": "Ritmo amable", "var1": "Ritmo base", "var2": "Ritmo enfocado", "var3": "Ritmo intensivo", "var4": "Ritmo de semana ligera"}};
var FACTORS=[0.85,1.0,1.2,1.45,0.7];
function compute(a,b,c,d,f){var rem=Math.max(a-b,0);return [rem,d>0?rem/d:0,a>0?Math.min(a,b+c*f*d):b+c*f*d,a>0?b/a*100:0];}
function fmt(x){return (Math.round(x*100)/100).toLocaleString(undefined,{maximumFractionDigits:2});}
function run(){var v=[0,1,2,3].map(function(j){return parseFloat(document.getElementById('in'+j).value)||0;});
var f=FACTORS[parseInt(document.getElementById('variant').value,10)];
var r=compute(v[0],v[1],v[2],v[3],f);var mx=Math.max.apply(null,r.map(Math.abs).concat([1]));
document.getElementById('big').textContent=fmt(r[0]);
r.forEach(function(x,j){document.getElementById('out'+j).textContent=fmt(x);
document.getElementById('bar'+j).style.width=Math.min(100,Math.abs(x)/mx*100)+'%';});}
function setLang(l){if(!I18N[l])l='en';document.documentElement.lang=l==='pt'?'pt-BR':l;
try{localStorage.setItem('ara4197-lang',l);}catch(e){}
document.querySelectorAll('[data-i18n]').forEach(function(el){var k=el.getAttribute('data-i18n');
if(I18N[l][k])el.textContent=I18N[l][k];});
document.querySelectorAll('[data-lang]').forEach(function(b){b.classList.toggle('on',b.getAttribute('data-lang')===l);});}
document.querySelectorAll('[data-lang]').forEach(function(b){b.addEventListener('click',function(){setLang(b.getAttribute('data-lang'));});});
[0,1,2,3].forEach(function(j){document.getElementById('in'+j).addEventListener('input',run);});
document.getElementById('variant').addEventListener('change',run);
document.getElementById('variant').value='1';
document.getElementById('expbtn').addEventListener('click',function(){
var data={agent:'ara4197',lang:document.documentElement.lang,variant:document.getElementById('variant').value,
inputs:[0,1,2,3].map(function(j){return parseFloat(document.getElementById('in'+j).value)||0;})};
var a=document.createElement('a');a.href=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));
a.download='ara4197-data.json';a.click();URL.revokeObjectURL(a.href);});
document.getElementById('impfile').addEventListener('change',function(ev){
var file=ev.target.files[0];if(!file)return;var rd=new FileReader();
rd.onload=function(){try{var data=JSON.parse(rd.result);
if(data.inputs)data.inputs.forEach(function(v,j){document.getElementById('in'+j).value=v;});
if(data.variant!==undefined)document.getElementById('variant').value=data.variant;
if(data.lang)setLang(data.lang.slice(0,2));run();}catch(e){}};
rd.readAsText(file);});
var saved='en';try{saved=localStorage.getItem('ara4197-lang')||'en';}catch(e){}
setLang(saved);run();
</script></body></html>
HTML

  def self.serve
    server = HTTP::Server.new do |ctx|
      case {ctx.request.method, ctx.request.path}
      when {"GET", "/"}
        ctx.response.content_type = "text/html; charset=utf-8"
        ctx.response.print PAGE
      when {"GET", "/api/health"}
        ctx.response.content_type = "application/json"
        ctx.response.print %({"ok":true,"agent":"ara4197","port":#{PORT}})
      when {"GET", "/api/demo"}
        ctx.response.content_type = "application/json"
        ctx.response.print result_json(demo)
      when {"POST", "/api/calculate"}
        begin
          body = JSON.parse(ctx.request.body.not_nil!.gets_to_end)
          values = calculate(body["a"].as_f, body["b"].as_f, body["c"].as_f, body["d"].as_f,
            (body["variant"]?.try(&.as_i) || 1))
          ctx.response.content_type = "application/json"
          ctx.response.print result_json(values)
        rescue ex
          ctx.response.status_code = 400
          ctx.response.content_type = "application/json"
          ctx.response.print({"error" => ex.message}.to_json)
        end
      else
        ctx.response.status_code = 404
        ctx.response.print "not found"
      end
    end
    puts "ARA 4197 #{NAME_EN} at http://127.0.0.1:#{PORT}"
    server.bind_tcp "127.0.0.1", PORT
    server.listen
  end

  def self.main(args : Array(String))
    lang = "en"
    args = args.reject do |arg|
      if arg.starts_with?("--lang=")
        lang = arg.split("=", 2)[1]
        true
      else
        false
      end
    end
    case args[0]?
    when "demo", nil
      name = {"pt" => NAME_PT, "es" => NAME_ES}.fetch(lang, NAME_EN)
      puts name
      puts result_json(demo)
    when "calculate"
      nums = args[1, 4].map(&.to_f)
      variant = args[5]?.try(&.to_i) || 1
      puts result_json(calculate(nums[0], nums[1], nums[2], nums[3], variant))
    when "grafico"
      path = args[1]? || "assets/grafico.svg"
      File.write(path, grafico_svg)
      puts "wrote #{path}"
    when "serve"
      serve
    when "--version", "version"
      puts "ara4197 #{VERSION}"
    else
      puts "usage: ara4197 [demo|calculate A B C D [VARIANT]|grafico [PATH]|serve|--version] [--lang=en|pt|es]"
    end
  end
end
