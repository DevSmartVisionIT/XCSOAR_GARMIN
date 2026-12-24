"""Writes the user manual (HTML, to be printed to PDF) to the path given."""
import base64
import json
import subprocess
import sys
from pathlib import Path

SHOTS = Path(__file__).resolve().parent.parent / 'garmin' / 'loja'

def shot(name, caption):
    file = SHOTS / (name + '.png')
    # The store screenshots may be moved away for posting; the committed copy serves.
    raw = file.read_bytes() if file.exists() else subprocess.run(
        ['git', 'show', f'HEAD:garmin/loja/{name}.png'], cwd=SHOTS.parent.parent,
        capture_output=True, check=True).stdout
    data = base64.b64encode(raw).decode()
    return f'<figure><img src="data:image/png;base64,{data}"><figcaption>{caption}</figcaption></figure>'

MODELS = json.loads((Path(__file__).parent / 'modelos.json').read_text(encoding='utf-8'))
models = ''.join(f'<tr><td>{name}</td><td>XCnoPulso-{key}.prg</td></tr>' for key, name in MODELS)

body = f'''
<h1>XC no pulso — Manual</h1>
<p>Apoio ao voo de planador no relógio <b>Garmin</b> de tela redonda (lista no fim), com dados do XCSoar em um
celular Android. Software livre e gratuito (GPL-2.0-or-later). Versão experimental.</p>
<div class="warn"><b>Leia antes de voar.</b> Não é instrumento certificado, não foi validado em voo
e não substitui o XCSoar, os instrumentos do planador nem o julgamento do piloto. A altura de
chegada em casa é uma <b>estimativa</b>. Projeto independente, sem vínculo oficial com o XCSoar ou
a Garmin. Sem garantia de qualquer tipo.</div>

<h2>1. O que há nesta pasta</h2>
<table>
<tr><td><b>Manual-XC-no-pulso.pdf</b></td><td>Este manual</td></tr>
<tr><td><b>xcnopulso-ponte.apk</b></td><td>Ponte para o celular Android (8 ou mais novo)</td></tr>
<tr><td><b>relogios/XCnoPulso-MODELO.prg</b></td><td>App do relógio; baixe o do seu modelo (lista no fim).
Só o FR170 foi usado em um relógio de verdade</td></tr>
<tr><td><b>LICENSE.txt</b></td><td>Licença GPL</td></tr>
</table>
<p>Código-fonte: https://github.com/DevSmartVisionIT/XCSOAR_GARMIN</p>

<h2>2. Instalar no relógio</h2>
<ol>
<li>Ligue o relógio ao computador pelo cabo USB.</li>
<li>Copie o <b>.prg</b> do seu modelo para a pasta <b>GARMIN\\Apps</b> do relógio.</li>
<li>Desconecte o cabo com segurança. O arquivo pode sumir da pasta: o relógio o instala.</li>
<li>No relógio, procure <b>XC no pulso</b> na lista de atividades e aplicativos.</li>
</ol>
<p>A instalação por cabo nem sempre aparece de imediato; reinicie o relógio e procure de novo.</p>

<h2>3. Instalar no celular</h2>
<ol>
<li>Tenha o <b>Garmin Connect</b> instalado e o relógio pareado.</li>
<li>Instale <b>xcnopulso-ponte.apk</b> (o Android pede permissão para instalar de fora da loja).</li>
<li>Abra <b>XC no pulso</b>, toque em <b>Ligar a ponte</b> e permita as notificações.</li>
<li>Deixe a bateria do app como <b>Sem restrições</b>.</li>
<li>Com o app aberto no relógio, toque em <b>Testar no relógio</b>: deve aparecer 1234 m e +1,5 m/s.</li>
<li>Toque em <b>Salvar o script do XCSoar</b> e salve <b>init.lua</b> em
<b>Android/media/org.xcsoar.play/lua/</b> (XCSoar de fora da Play Store: <b>org.xcsoar/lua/</b>).
Se já houver um init.lua, junte os dois.</li>
<li>Toque em <b>Escolher a pasta do XCSoar (org.xcsoar.play)</b> e escolha <b>org.xcsoar.play</b>.</li>
<li>Feche e reabra o XCSoar.</li>
</ol>

<h2>4. Botões do relógio</h2>
<table>
<tr><td><b>UP / DOWN</b></td><td>Passa pelas telas de voo</td></tr>
<tr><td><b>START</b></td><td>Ação da tela (registrar, lastro, largada, próximo ponto); nas outras, abre o menu</td></tr>
<tr><td><b>Segurar UP</b></td><td>Menu: estatísticas, logbook, ajustes, som, idioma, sair</td></tr>
<tr><td><b>BACK</b></td><td>Volta para a tela Voo. Não fecha o app</td></tr>
</table>
<p>Idiomas: português, inglês, alemão, francês e espanhol (menu &gt; Idioma / Language).</p>

<h2>Tela ligada em voo</h2>
<p>Com um voo em andamento, o app pede que a tela fique acesa com 60% de brilho (menu &gt; <b>Tela em voo</b>:
30%, 60%, 100% ou como está no relógio). Telas AMOLED limitam por quanto tempo um app pode mantê-las
acesas. Para não apagar, ative no relógio o <b>Always On / Sempre ligado</b> nas configurações de tela
(se houver a opção "Durante a atividade", ative nela). Gasta mais bateria.</p>

<h2>5. Telas de voo</h2>
<p>As imagens usam dados de demonstração.</p>
<div class="grid">
{shot('01-flight', '<b>Voo:</b> vario, altura, velocidade, planeio, rumo, vento e próximo ponto')}
{shot('03-final-glide', '<b>Casa:</b> distância, rumo e chegada à pista')}
{shot('02-thermal', '<b>Térmica:</b> abre sozinha ao girar; o número do centro é a média dos últimos 30 s')}
{shot('05-task', '<b>Prova:</b> ponto ativo')}
{shot('04-start-gate', '<b>Largada:</b> só em competição')}
{shot('06-arm', '<b>Registrar:</b> envia o pedido; confira no XCSoar')}
{shot('07-ballast', '<b>Lastro:</b> START ao abrir e ao fechar a válvula')}
</div>

<h2>6. Casa (pista)</h2>
<p>A pista é o local onde o celular esperou parado por 30 s antes da decolagem, ou onde se toca em
<b>Marcar a pista aqui</b> na ponte. Sem nenhum dos dois, vale a largada da prova. A chegada marcada
com <b>~</b> usa a polar do planador escolhido (sem planador, a razão fixa da ponte), o vento e a altura de
segurança do XCSoar. <b>Não considera o relevo.</b></p>

<h2>Planador e pista</h2>
<p>Na ponte, escolha a pasta do XCSoar. No relógio, <b>menu &gt; Planador</b> lista os planadores de
<b>planes</b> e <b>menu &gt; Pista</b> lista os aeródromos mais próximos dos arquivos de <b>waypoints</b>.
Na ponte, <b>Planadores do catálogo do XCSoar</b> marca outros planadores, sem criar arquivos.
<b>Menu &gt; Prova</b> lista as provas salvas na pasta <b>tasks</b>. A prova escolhida é carregada no XCSoar
(salve o script novo e reabra o XCSoar). Um "Go To" feito no XCSoar aparece com o nome do waypoint. Com um planador escolhido, a chegada em casa e a velocidade ideal usam a polar dele e o MCReady, sem
corrigir lastro, mosquitos nem relevo.</p>

<h2>7. Voos e largada</h2>
<p>Antes de decolar, escolha o tipo em <b>Logbook &gt; Tipo do voo</b>: local, competição, instrução
ou navegação. A tela de largada só aparece em competição. Cada voo novo começa zerado; o logbook
fica guardado. Na largada, START marca o aviso "a faixa abre em N minutos" e, depois da abertura,
dois toques registram a sua largada.</p>

<h2>8. Estatísticas</h2>
<div class="grid">
{shot('09-legs', 'Pernas: distância e velocidade')}
{shot('10-climb-bands', 'Subida por faixa de altura')}
{shot('11-thermals', 'Térmicas por lado de giro')}
{shot('12-climb-time', 'Tempo por razão de subida e % girando')}
{shot('13-wind', 'Vento por altura')}
{shot('14-score', 'Pontuação')}
</div>

<h2>9. Limitações conhecidas</h2>
<ul>
<li>O XCSoar não exporta por script a velocidade ideal nem o estado "registrado" (armado no XCSoar).</li>
<li>Funcionamento com o celular em segundo plano ou de tela apagada ainda não foi verificado.</li>
<li>Se o XCSoar ficar lento, renomeie init.lua para init.off e reabra o XCSoar.</li>
<li>O arquivo IGC gravado pelo relógio não é homologado; o registro oficial continua no XCSoar ou no
seu logger.</li>
</ul>

<h2>10. Modelos e arquivos</h2>
<p>Ficam de fora os relógios de tela quadrada, os Instinct de tela monocromática e os com pouca memória.
Em relógios de toque sem botões UP/DOWN, deslize a tela para trocar de página. Nos antigos de 240 px o texto
pode ficar apertado.</p>
<table>{models}</table>
'''

style = '''
@page { size: A4; margin: 16mm; }
body { font: 10.5pt/1.45 "Segoe UI", Arial, sans-serif; color: #15191d; }
h1 { font-size: 22pt; margin: 0 0 6pt; }
h2 { font-size: 13pt; margin: 16pt 0 6pt; break-after: avoid; }
table { border-collapse: collapse; width: 100%; }
td { border-bottom: 1px solid #ccc; padding: 4pt 6pt; vertical-align: top; }
.warn { border: 2px solid #b42318; padding: 8pt 10pt; }
.grid { display: flex; flex-wrap: wrap; gap: 8pt; }
figure { width: 30%; margin: 0; break-inside: avoid; text-align: center; font-size: 9pt; }
img { width: 100%; border-radius: 50%; background: #000; }
'''
Path(sys.argv[1]).write_text(
    f'<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>XC no pulso</title>'
    f'<style>{style}</style><body>{body}</body></html>', encoding='utf-8')
