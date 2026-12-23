# Contrato provisório de recepção Android -> Garmin (v1)

**Não há aplicação Android Bridge pronta neste pacote.** O callback do relógio pode receber mensagens via `Communications.registerForPhoneAppMessages`, mas isso depende de uma aplicação Android que envie pacotes compatíveis via Garmin Mobile SDK. Um pacote aceito indica **mensagem recebida**, não prova que o XCSoar realmente forneceu o conteúdo.

Mensagem ilustrativa para teste, com dicionário de chaves de texto:

```json
{
  "v": 1,
  "type": "telemetry",
  "origin": "xcsoar",
  "sid": "sessao-exemplo-123",
  "seq": 17,
  "alt_m": 1261.0,
  "speed_mps": 12.5,
  "heading_deg": 147.0,
  "vario_mps": 1.4,
  "circling": true
}
```

- `v` número 1, `type` igual a `telemetry`, `origin` igual a `xcsoar`.
- `sid` string não vazia que identifica uma sessão de transmissão; `seq` inteiro não negativo, crescente por sessão.
- Medidas opcionais: `alt_m` (-500 a 12000), `speed_mps` (0 a 150), `heading_deg` (0 a 360), `vario_mps` (-30 a 30) e `circling` booleano.
- Medidas opcionais das telas (o relógio já lê; ainda sem comprovação de que o XCSoar as exporta): `agl_m`, `wind_from_deg` (direção de onde o vento vem), `wind_mps`, `bearing_deg` e `distance_m` até o alvo, `wpt` (texto), `delta_s`, `flight_s`, `task_s`, `task_speed_mps`, `glide_ratio` (planeio instantâneo, 0 a 200), `thermal_bearing_deg`, `thermal_avg_mps`, `arrival_m` (altura de chegada no próximo ponto), `home_bearing_deg`, `home_distance_m` e `home_arrival_m` (retorno ao local de decolagem).
- Estatísticas: `leg_speeds_mps` e `leg_distances_m` (listas com a velocidade média e a distância voada de cada perna), `score_points`, `score_distance_m` e `score_speed_mps` (pontuação calculada pelo XCSoar). As faixas de subida e de vento por altura são montadas no relógio a partir de `alt_m`, `vario_mps`, `circling`, `wind_from_deg` e `wind_mps`. As térmicas são detectadas no relógio a cada segundo, com vario e rumo do XCSoar ou do Garmin: subida acima de 0,2 m/s, encerrada após 20 s sem subir; conta se durar 30 s, tiver média acima de 0,3 m/s e girar pelo menos uma volta completa (que define o lado, e deixa o reboque de fora).
- O relógio rejeita sequência repetida ou fora de ordem; em um novo `sid` reinicia sequência.
- Qualquer pacote ausente por mais de 5 s é considerado vencido: o valor remoto não poderá ser exibido como recente.
- A abertura automática de GIRANDO em modo XCSoar/Híbrido exige pelo menos 3 mensagens subsequentes com `circling = true` e `vario_mps > +0.5`. Isto é **apenas um ensaio**, não um detector validado para voo. O relógio não gera IGC.
- Campos adicionais, como tarefa, AAT, AGL, centro de térmica, velocidade/vento e confirmação de IGC, exigem uma segunda revisão de protocolo e comprovação de exportação pelo XCSoar real.
- No modo Híbrido, a preferência remota/local ainda é **por disponibilidade**, não pelo primeiro sensor que alterar de forma confiável. A regra aprovada será implementada após medir cadência, ruído e latência.

## Armar e avisos

- Telefone para relógio: `armed` (booleano, estado real no XCSoar), `wpt_type` (`start`, `turnpoint` ou `area`), `event` (texto até 18 caracteres) com `event_id` (inteiro crescente por sessão). Cada `event_id` novo vibra o relógio e mostra o aviso por 6 s. O relógio corta `wpt` em 8 caracteres.
- Relógio para telefone, após duas confirmações no botão START: `{"v":1,"type":"command","cmd":"arm"|"disarm","sid":...,"cmd_id":n}`. "Comando enviado" significa apenas que a mensagem saiu do relógio.
- **Sincronismo:** o XCSoar é a única fonte do estado. O celular envia `armed` em todos os pacotes, inclusive quando o piloto arma na tela do XCSoar, e o relógio segue (com vibração na mudança). Depois de um comando, o celular aplica no XCSoar e devolve o `armed` resultante; sem essa confirmação em 10 s o relógio mostra `SEM CONFIRMACAO` e não reenvia sozinho.
- No XCSoar, o candidato é `xcsoar.fire_legacy_event("ArmAdvance", "on"|"off")` (API Lua de transição, [evento ArmAdvance](https://xcsoar.readthedocs.io/en/latest/input_events.html)). **Não testado.** A API Lua não expõe o estado armado nem o tipo do ponto, e não recebe conexões: o script teria de consultar a ponte, e a confirmação de `armed` exige outra fonte.
- Em pontos com alvo variável (AAT), armar avança a prova imediatamente.

## Planeio final (tela Casa)

- `mc_mps` (MacCready ajustado no XCSoar, 0 a 10) e `stf_mps` (velocidade ideal, 0 a 150).
- `home_arrival_m`: altura de chegada calculada pelo XCSoar, com a polar, o vento, o terreno e a altura de segurança dele. Zero é a faixa: positivo põe a bolinha acima (verde), negativo abaixo (vermelha); o curso total é de 300 m.

## Lastro

O lastro restante não vem do celular: é um cronômetro do relógio. O piloto ajusta o tempo total de alijamento (segurar UP na tela Lastro) e aperta START ao abrir e ao fechar a válvula. É uma estimativa por tempo; o relógio não mede o nível dos tanques.

## Barras de altura (tela Voo)

`task_arrival_m`: altura de chegada no fim da prova calculada pelo XCSoar; negativo é o que ainda falta subir. A barra esquerda mostra esse valor e a direita o `arrival_m` do ponto em tela. Zero no centro, curso de 1000 m.

## Backup IGC

O relógio grava a atividade em FIT com a altitude de pressão no campo `press_alt`. `python garmin/tools/fit2igc.py voo.fit` gera o `.igc` no computador. É um backup, sem assinatura e sem homologação.

## Alarmes

Alarme longo quando a faixa abre; alerta curto quando `armed` passa a `true` e quando `task_index` avança (aparece "<ponto> BATIDO"). O ponto batido depende do XCSoar: o relógio não tem as coordenadas da prova.

## Largada

A faixa é registrada no relógio: START ao receber o aviso ("abre em N min", N ajustável) e dois toques em START ao largar. A hora de largada ainda não é detectada automaticamente. `first_wpt` e `first_bearing_deg` (ponto 01 e proa a partir da largada) substituem o que foi digitado no relógio. O ponto 0 (largada) usa `start_distance_m` e `start_bearing_deg`; sem eles, o ponto marcado no relógio ou o local de decolagem.

## Pontos da prova

`task_points` (até 20 itens `[nome, distância_m, altura_de_chegada_m]`, na ordem da prova, calculados pelo XCSoar) e `task_index` (ponto ativo, a partir de 0). No Voo, START mostra os pontos à frente (`VER 3/4`, em âmbar) e BACK volta ao ativo (`IR 2/4`, em verde); a volta também é automática em 15 s ou quando `task_index` muda. É só consulta: o relógio não muda o ponto ativo.

Segurança: não inclua arquivos IGC, dados pessoais ou tokens no pacote de telemetria. Não confunda os sinais do simulador com valores aeronauticamente confiáveis.
