# Hex Voice Toggle

**Português** | [English](README.en.md)

Widget nativo do **KDE Plasma 6** para controlar o ditado do Hex diretamente do painel.

O widget mostra um único botão redondo de microfone, sem popup, e reflete o estado real do Hex por meio da CLI oficial. Um clique — ou o atalho global configurável — inicia e encerra a captura usando sempre o mesmo comando: `hex dictation toggle --json`.

## Recursos

- **Botão compacto e redondo**: círculo preenchido com a cor do estado real e ícone de microfone branco no centro.
- **Sem popup**: clicar no botão apenas alterna o ditado; nenhuma janela ou painel é aberto.
- **Cores baseadas no estado real do Hex**:
  - **Verde** (`#27ae60`): Hex ocioso e listener ativo.
  - **Vermelho** (`#da4453`): gravando ou transcrevendo.
  - **Cinza** (`#7f8c8d`): indisponível, desconhecido, CLI ausente, Hex fechado, listener parado ou resposta inválida.
- **Atalho global oficial do Plasma**: configurável em **Configurar Hex Voice Toggle… → Atalhos de teclado** (padrão sugerido: `Meta+Alt+H`).
- **Tamanho ajustável**: botão de 24 a 64 px (padrão 48 px), com página própria de configuração em **Aparência**.
- **Execução assíncrona**: não bloqueia o Plasma e evita processos de toggle concorrentes.
- **Tratamento de erros**: exibe estado cinza e mensagem na dica quando a CLI falha, demora demais ou retorna dados inválidos.
- **Instalação local por usuário**: não requer privilégios de administrador.

## Estados

| Estado | Cor | Condição |
| --- | --- | --- |
| Pronto | Verde | `capture.state == "idle"` e `listener.running == true` |
| Ativo | Vermelho | `capture.state == "recording"` ou `"transcribing"` |
| Indisponível | Cinza | Qualquer outra situação, incluindo falha ou estado não confirmado |

O widget nunca fica verde sem uma resposta válida de `hex status --json`.

## Requisitos

- KDE Plasma 6 (testado em Kubuntu 26.04, Plasma 6.6.7, sessão Wayland).
- Hex 3.9.1 ou compatível, com a CLI `hex` disponível no `PATH` do Plasma.
- `kpackagetool6` para instalação.
- `qdbus6` apenas para o script opcional `configure-panel.sh`.

O widget **não** inicia, encerra ou reinicia o Hex e **não** altera as configurações do Hex.

## Instalação

```bash
git clone https://github.com/SM-Projetos/Hex_Voice_Toggle.git
cd Hex_Voice_Toggle
./install.sh
```

O script instala ou atualiza o pacote em:

```text
~/.local/share/plasma/plasmoids/org.hex.voicetoggle
```

### Adicionar ao painel

1. Clique com o botão direito no painel do Plasma.
2. Escolha **Adicionar widgets…**.
3. Procure por **Hex Voice Toggle** e arraste-o para o painel.

Como alternativa, o script abaixo adiciona o widget ao primeiro painel e configura o atalho global padrão (`Meta+Alt+H`):

```bash
./configure-panel.sh Meta+Alt+H
```

## Uso

- **Clique no botão**: inicia a captura quando o Hex está ocioso e encerra quando está gravando.
- **Atalho global**: executa exatamente a mesma função do botão.
  - Configure em: botão direito no widget → **Configurar Hex Voice Toggle…** → **Atalhos de teclado**.
  - O atalho padrão do script é `Meta+Alt+H`. Ele não substitui o atalho próprio do Hex (`Meta+Z`).
- **Dica ao passar o mouse**: informa o estado atual, o andamento do toggle e o atalho configurado.

## Configuração do widget

Botão direito no widget → **Configurar Hex Voice Toggle…**:

- **Aparência**: ajusta o diâmetro do botão redondo entre 24 e 64 px, com pré-visualização.
- **Atalhos de teclado**: define o atalho global oficial do Plasma.

Configurações persistidas:

- `buttonSize` (inteiro, padrão `48`): diâmetro do botão em pixels.
- `hexBinary` (texto, padrão `hex`): nome no `PATH` ou caminho absoluto da CLI do Hex.

## Como funciona

- O estado visual é derivado exclusivamente da saída de `hex status --json`.
- O acionamento usa exclusivamente `hex dictation toggle --json`.
- Os comandos são executados de forma assíncrona pelo `DataSource` do tipo `executable` do Plasma.
- Há no máximo um toggle em andamento; acionamentos repetidos durante a execução são ignorados.
- O polling é adaptativo: mais lento quando ocioso, mais rápido durante gravação/transcrição e com confirmação acelerada após um toggle.
- Timeouts evitam que uma CLI travada deixe o widget preso em um estado antigo.
- O atalho global utiliza `Plasmoid.globalShortcut` e o sinal `Plasmoid.onActivated` do applet, o mesmo mecanismo da página de atalhos do Plasma.

## Estrutura do projeto

```text
.
├── LICENSE
├── README.en.md
├── README.md
├── configure-panel.sh
├── install.sh
└── org.hex.voicetoggle/
    ├── metadata.json
    └── contents/
        ├── config/
        │   ├── config.qml
        │   └── main.xml
        └── ui/
            ├── main.qml
            └── config/
                └── ConfigAppearance.qml
```

## Desinstalação

1. Remova o widget do painel pelo menu de contexto.
2. Remova o pacote:

```bash
kpackagetool6 --type Plasma/Applet --remove org.hex.voicetoggle
```

## Limitações

- Requer Plasma 6; não é compatível com Plasma 5.
- Depende da CLI e do serviço do Hex em execução para exibir o estado real.
- Se o listener do Hex estiver parado, o widget aparece cinza em vez de verde.
- A transcrição e o histórico continuam sendo exibidos e gerenciados pelo próprio Hex.

## Licença

GPL-3.0-or-later. Consulte o arquivo [`LICENSE`](LICENSE).
