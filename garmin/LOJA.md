# Publicação na loja Connect IQ

## Beta (só o desenvolvedor instala)

Arquivo: `bin/XCPulso-beta.iq`. Usa um identificador próprio, diferente do que está em `manifest.xml`, porque beta e versão pública não podem compartilhar o mesmo. Para gerar uma atualização do beta, reutilize este identificador: `a18e282150f24979900ab38d6d02e92b`.

## Texto para a página

**Nome:** XC no pulso

**Descrição (português):**
Apoio ao voo de planador no pulso: variômetro com bipes, tela de térmica, altura, navegação, largada, lastro, logbook e estatísticas do voo. Não é instrumento certificado e não substitui os instrumentos da aeronave. Não gera registro de voo homologado. Dados de prova vindos do celular dependem de um aplicativo que ainda não está disponível.

**Description (English):**
Glider flying aid on your wrist: audio variometer, thermal page, altitude, navigation, start gate, ballast timer, logbook and flight statistics. Not a certified instrument; it does not replace the aircraft instruments. It does not produce an approved flight record. Task data from a phone needs a companion app that is not available yet.

## Venda

Regras lidas em 22/12/2026 em developer.garmin.com/connect-iq/monetization:

- O cadastro de vendedor exige entidade legal nos EUA, Canadá, Austrália, Singapura, Reino Unido ou na maior parte da Europa. **O Brasil não está na lista.**
- Taxa anual de US$ 100; a Garmin fica com 15% do preço sem impostos.
- Compradores no Brasil podem comprar, e o Forerunner 170 é compatível.

## Chave de assinatura

Atualizações na loja precisam ser assinadas com a mesma chave: `%LOCALAPPDATA%\XCFlight\Keys\developer_key.der`. Guarde uma cópia segura fora deste computador e nunca a coloque no repositório.
