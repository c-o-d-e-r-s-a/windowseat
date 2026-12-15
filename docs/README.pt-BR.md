# WindowSeat

[English](../README.md) · [Español](README.es.md) · **Português (Brasil)** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> Tradução automática, aguardando revisão de uma pessoa nativa. A versão em inglês ([README.md](../README.md)) é a original.

**Uma vista nova toda vez que você abre o notebook.**

O WindowSeat dá à sua área de trabalho do Windows um papel de parede em movimento (um vídeo curto em loop, como um trem passando ao pôr do sol ou neve caindo sobre um lago) e troca para você automaticamente. Cada papel de parede aparece uma vez antes de qualquer repetição.

> **Status: em desenvolvimento.** Ainda não está pronto para instalar. Esta página descreve como o WindowSeat vai funcionar.

---

## O que você precisa

- Um computador com **Windows 10 ou Windows 11**
- Conexão com a internet **somente durante a instalação**. Depois disso, tudo funciona offline.

O WindowSeat usa o aplicativo gratuito [Lively Wallpaper](https://github.com/rocksdanister/lively) para reproduzir os vídeos. Se você não o tem, o instalador o obtém para você na fonte oficial.

## Instalar

1. Baixe o **`Windowseat-Setup.exe`** na [página de versões](../../../releases).
2. Clique duas vezes nele.
   - Se o Windows disser *"O Windows protegeu o computador"*, clique em **Mais informações** e depois em **Executar assim mesmo**. Essa mensagem aparece para aplicativos novos que ainda não são muito conhecidos. Você pode ler todo o código do WindowSeat nesta página.
3. Escolha **quando o papel de parede deve mudar**.
4. Deixe marcada a opção **"Baixar pacote inicial de papéis de parede"** se quiser uma coleção pronta de papéis de parede gratuitos (o tamanho aparece ao lado da caixa). Desmarque se quiser usar só seus próprios vídeos.
5. Clique em **Instalar**.

Pronto. Você não precisa de senha de administrador.

## Escolha quando ele muda

Abra **Configurações do WindowSeat** no menu Iniciar e escolha uma opção:

| Opção | O que acontece |
|---|---|
| **Toda vez que eu voltar ao computador** *(padrão)* | Um papel de parede novo quando você liga, reativa ou desbloqueia o computador |
| **Uma vez por dia** | Um papel de parede novo por dia |
| **A cada poucas horas** | Você escolhe quantas horas |
| **Somente quando eu ligar o computador** | Um papel de parede novo só depois de entrar no Windows |
| **Nunca (eu mesmo troco)** | Use **Trocar papel de parede agora** quando quiser |

## Adicionar ou remover papéis de parede

- **Adicionar os seus:** clique em **Abrir minha pasta de papéis de parede** nas configurações e coloque arquivos de vídeo (`.mp4`, `.webm`) nela. O WindowSeat os encontra automaticamente.
- **Remover um:** apague-o dessa pasta.
- **Remover todos os papéis de parede iniciais:** apague a pasta **Starter pack**.
- **Obter os papéis de parede iniciais depois:** clique em **Baixar papéis de parede iniciais** nas configurações.

## Encontre mais papéis de parede

Clique em **Encontrar mais papéis de parede** nas configurações ou abra estas páginas (em inglês):

- [Melhores sites de papéis de parede](wallpaper-sites.md): bons lugares para baixar papéis de parede animados e como se manter seguro ao fazer isso.
- [Minhas recomendações](my-recommendations.md): meus papéis de parede animados favoritos, cada um com link para a página onde você pode baixá-lo.

Baixe um vídeo e coloque na sua pasta de papéis de parede. É só isso.

## Troque agora mesmo

- Clique em **Trocar papel de parede agora** no menu Iniciar, ou
- pressione **Ctrl + Alt + W**.

## Desinstalar

Abra **Configurações → Aplicativos → Aplicativos instalados** do Windows, encontre **WindowSeat** e clique em **Desinstalar**. O WindowSeat remove tudo o que adicionou. O Lively Wallpaper continua instalado; você pode removê-lo do mesmo jeito, se quiser.

## Sua privacidade

- O WindowSeat **nunca se conecta à internet por conta própria**. Não tem contas, anúncios, rastreamento nem verificação de atualizações.
- Ele só fica online em dois casos, e somente se você concordar:
  - para instalar o Lively, se você não o tem;
  - para baixar o pacote inicial de papéis de parede da página do projeto no GitHub.
- O pacote inicial é verificado por uma impressão digital (SHA256) antes de ser extraído. Se ela não coincidir exatamente, o pacote é apagado, então você só recebe os arquivos que publicamos.
- Seus papéis de parede e configurações ficam no seu computador.
- Ele roda somente com a sua conta de usuário, nunca como administrador.
- O Lively Wallpaper é outro aplicativo, com sua própria verificação de atualizações. Veja [a página do Lively](https://github.com/rocksdanister/lively) para detalhes.

## Perguntas

**Deixa meu computador lento ou gasta bateria?**
O Lively pausa o vídeo quando um jogo ou aplicativo em tela cheia está aberto, e você pode fazê-lo pausar na bateria nas configurações do Lively. O WindowSeat em si só roda por cerca de um segundo quando troca o papel de parede.

**Tenho duas telas. O que acontece?**
Você pode mostrar o mesmo papel de parede em todas as telas ou um diferente em cada uma (nas configurações).

**Posso usar minhas próprias fotos?**
Sim. Imagens e GIFs também funcionam, desde que o Lively consiga reproduzi-los.

## Créditos

- Reprodução de papéis de parede por [Lively Wallpaper](https://github.com/rocksdanister/lively), de rocksdanister.
- Todos os papéis de parede do pacote inicial são de domínio público. O autor e a fonte de cada um estão em [`packs/starter/pack.csv`](../packs/starter/pack.csv) e em `credits.txt` na sua pasta Starter pack.
- Os papéis de parede das páginas de recomendações pertencem aos seus criadores e não estão incluídos no WindowSeat.

## Licença

O código do WindowSeat é distribuído sob a [Licença Apache 2.0](../LICENSE).
