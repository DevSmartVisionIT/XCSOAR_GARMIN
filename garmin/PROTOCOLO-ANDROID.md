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
- Medidas opcionais das telas (o relógio já lê; ainda sem comprovação de que o XCSoar as exporta): `agl_m`, `wind_from_deg` (direção de onde o vento vem), `wind_mps`, `bearing_deg` e `distance_m` até o alvo, `wpt` (texto), `delta_s`, `flight_s`, `task_s`, `ballast_s`, `task_speed_mps`, `thermal_bearing_deg` e `thermal_avg_mps`.
- O relógio rejeita sequência repetida ou fora de ordem; em um novo `sid` reinicia sequência.
- Qualquer pacote ausente por mais de 5 s é considerado vencido: o valor remoto não poderá ser exibido como recente.
- A abertura automática de GIRANDO em modo XCSoar/Híbrido exige pelo menos 3 mensagens subsequentes com `circling = true` e `vario_mps > +0.5`. Isto é **apenas um ensaio**, não um detector validado para voo. O relógio não gera IGC.
- Campos adicionais, como tarefa, AAT, AGL, centro de térmica, velocidade/vento e confirmação de IGC, exigem uma segunda revisão de protocolo e comprovação de exportação pelo XCSoar real.
- No modo Híbrido, a preferência remota/local ainda é **por disponibilidade**, não pelo primeiro sensor que alterar de forma confiável. A regra aprovada será implementada após medir cadência, ruído e latência.

Segurança: não inclua arquivos IGC, dados pessoais ou tokens no pacote de telemetria. Não confunda os sinais do simulador com valores aeronauticamente confiáveis.
