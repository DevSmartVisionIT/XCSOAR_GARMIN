# Evolução do relógio junto com o computador de voo

Avaliação de 23/12/2026, feita pela leitura do código e das duas prévias. Nada foi testado em voo.

## Situação atual

Cadeia: XCSoar → script Lua → HTTP local → ponte Android → Garmin Mobile SDK → relógio.

Funciona:
- Ligação relógio e ponte confirmada no Xiaomi 15T com o Forerunner 170.
- Relógio voa sozinho (GPS, térmica, largada, lastro, livro).
- Cinco idiomas; escolha de prova, planador e pista pelo relógio (ainda sem teste real).

Limites:
- O script Lua não recebe pontos da prova, ponto ativo, velocidade ideal, chegada em casa nem nomes.
  A ponte lê os arquivos e recalcula por conta própria: são estimativas que podem divergir do XCSoar.
- O XCSoar ficou lento e instável com o script (relato do piloto).
- FlightView.mc (1.180 linhas) e FlightSession.mc (1.100) concentram quase tudo.
- As mudanças recentes estão sem commit.

## Prévia nova x relógio de hoje

A tela "Relógio Garmin" da prévia promete o que ainda não existe:
- ligar e desligar telas e escolher os 4 campos da tela de voo pelo celular;
- testes pelo celular (vibração, som, tela, botões, atraso, GPS);
- alertas do celular no relógio (trem, espaço aéreo, hora de voltar, água);
- unidades por grandeza, iguais às do celular (o relógio só alterna métrico e imperial);
- batimento cardíaco no registro.

## O que o app Android (outro chat) já definiu

- Fork criado em DevSmartVisionIT/XCSoar; primeira compilação, ainda sem mudanças nossas, disparada em 23/12.
- Prévia `prototipo-computador-de-voo.html`: o termo "armar" virou "registrar" (largada, ponto) e
  "MacCready" virou "MCReady". O relógio deve usar os mesmos termos.
- Botão de faixa na tela de voo: contagem até abrir, depois "Faixa aberta" e "Largou hh:mm".
  O relógio deve mostrar o mesmo estado.
- MCReady AUTO/MANUAL: o relógio precisa mostrar qual está valendo.

## Decisão de arquitetura

O Garmin Mobile SDK é proprietário. Colocá-lo dentro de um fork GPL do XCSoar é problema de
licença e dificulta o projeto XCSoar aceitar as melhorias.

- **A (recomendada agora):** a ponte continua um app separado; o fork entrega a ela os dados
  completos por um protocolo local documentado.
- **B (experimentar):** o relógio liga direto ao XCSoar por Bluetooth LE. O Connect IQ faz o papel
  central (API 3.1.0 ou mais nova) e o fork teria de anunciar o serviço. Dispensa SDK e ponte. A confirmar:
  tamanho dos pacotes, estabilidade, quais relógios, e convivência com FLARM/vário por Bluetooth.

## Etapas

| Etapa | Entrega | Pronto quando |
|---|---|---|
| 0. Estabilizar | commit, teste dos menus e da prova no aparelho, um voo | voo inteiro sem travar nem perder ligação |
| 1. Protocolo v2 | contrato escrito e versionado; celular manda no estado; ponto ativo, armado e prova sincronizados | trocar ponto em um lado aparece no outro |
| 2. Telas | Voo, Navegação, Prova, Térmica, Largada, Lastro, Estatísticas, iguais à prévia | prévia e relógio conferidos tela a tela |
| 3. Celular comanda | configuração, testes e alertas (funciona já na ponte atual) | nada precisa ser ajustado no relógio |
| 4. Fork | dados nativos substituem o script Lua e os cálculos da ponte | valores do relógio iguais aos do XCSoar |
| 5. Bluetooth direto | protótipo da opção B | decisão: manter ou aposentar a ponte |

As etapas 0 a 3 não dependem do fork.
