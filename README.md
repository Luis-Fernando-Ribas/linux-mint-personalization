# Linux Mint Personalization

Projeto pessoal de personalização e organização de um ambiente Linux Mint utilizando o gerenciador de janelas **i3wm**.

O objetivo é construir um ambiente desktop funcional, organizado, visualmente consistente e reproduzível, permitindo instalar as configurações e ferramentas em outras máquinas sem depender dos caminhos e das características específicas do computador original.

> **Status:** Em desenvolvimento — preparação da versão 1.0.0.

## Funcionalidades

- **i3wm:** gerenciamento de janelas, atalhos e espaços de trabalho.

- **Conky:** painel de monitoramento de hardware, sistema, rede e bateria.

- **Fastfetch:** exibição de informações do sistema em terminal personalizado.

- **Nitrogen:** gerenciamento e restauração do papel de parede.

- **Rofi:** menu de energia.

- **Flameshot:** captura de tela.

- **Volumeicon:** controle de áudio pela área de notificação.

- **Scripts auxiliares:** inicialização do ambiente, gerenciamento de painéis e utilitários.


## Estrutura do projeto

```
linux-mint-personalization/
├── config/
│   ├── conky/
│   │   └── conky.conf
│   ├── fastfetch/
│   │   └── config.jsonc
│   ├── i3/
│   │   └── config
│   └── nitrogen/
│       └── nitrogen.cfg
├── packages/
│   └── apt-packages.txt
├── scripts/
│   ├── conky-dashboard.sh
│   ├── get-network-interface.sh
│   ├── pokemon
│   ├── power-menu.sh
│   └── start-desktop.sh
├── install.sh
├── .gitignore
└── README.md
```

## Tecnologias e ferramentas

- Linux Mint

- Bash

- i3wm

- Conky

- Fastfetch

- Rofi

- Nitrogen

- jq

- Git e GitHub


## Instalação

### 1. Clonar o repositório

```
git clone https://github.com/Luis-Fernando-Ribas/linux-mint-personalization.git

cd linux-mint-personalization
```

### 2. Instalar as dependências

A lista de pacotes APT está disponível em `packages/apt-packages.txt`.

Para instalar os pacotes listados:

```
sudo apt update

sudo apt install $(grep -Ev '^[[:space:]]*(#|$)' packages/apt-packages.txt)
```

O Fastfetch não está incluído nessa lista e deve ser instalado separadamente, caso desejado.

### 3. Executar o instalador

```
chmod +x install.sh

./install.sh
```

**Importante:** execute o instalador como usuário comum, sem `sudo`.

O instalador verifica o usuário de execução, a compatibilidade do sistema operacional, as dependências obrigatórias e os destinos de instalação antes de aplicar as configurações.

O projeto foi desenvolvido inicialmente para Linux Mint e aceita também distribuições identificadas como baseadas em Ubuntu ou Debian.

Durante a instalação, são identificadas automaticamente a interface de rede e a bateria disponíveis no equipamento. Quando algum desses componentes não é detectado, a seção correspondente é removida da configuração do Conky, preservando as demais funcionalidades.

### 4. Aplicar as configurações

Após a instalação, reinicie ou recarregue a sessão do i3 para aplicar as configurações.

## Segurança e preservação de configurações

O instalador foi desenvolvido para evitar alterações desnecessárias e preservar arquivos existentes.

- Verifica os destinos antes de instalar.

- Interrompe a instalação quando encontra links simbólicos nos destinos previstos.

- Cria backups dos arquivos que serão substituídos.

- Evita substituir arquivos que já possuem o mesmo conteúdo.

- Instala scripts com permissões de execução.

- Evita depender de caminhos específicos do computador original.

- Não substitui a configuração pessoal de papel de parede do Nitrogen (`bg-saved.cfg`).


Os backups são armazenados em:

```
~/.local/state/linux-mint-personalization/backups/
```

**Limitação:** o instalador ainda não possui rollback automático global caso ocorra uma falha durante a aplicação das alterações.

## Dependências opcionais

Algumas funcionalidades dependem de ferramentas adicionais:

|Ferramenta|Funcionalidade|
|---|---|
|Conky|Painéis de monitoramento|
|Fastfetch|Informações do sistema|
|Nitrogen|Papel de parede|
|Volumeicon|Controle de áudio|
|Flameshot|Capturas de tela|
|GNOME Terminal|Terminal personalizado|
|pactl|Atalhos de volume|
|nm-applet|Ícone de rede|

O pacote `lm-sensors` permite obter informações de sensores de hardware utilizadas pelo Conky.

## Limitações conhecidas

- O funcionamento dos sensores depende do hardware e da disponibilidade de `lm-sensors`.

- O Fastfetch não é instalado automaticamente.

- O comando `pokemon` depende do Fastfetch e requer que `~/.local/bin` esteja no PATH para ser executado diretamente pelo terminal.

- O projeto foi desenvolvido e testado inicialmente no Linux Mint. A compatibilidade com outras distribuições baseadas em Ubuntu ou Debian não representa garantia de funcionamento em todos os ambientes.


## Desenvolvimento

O projeto foi desenvolvido em etapas, com atualizações e commits publicados progressivamente no GitHub.

O foco está na portabilidade das configurações, na segurança do instalador, na organização dos componentes e na possibilidade de reproduzir o ambiente em outras máquinas.

## Autor

**Luis Fernando dos Santos Ribas**

GitHub: [Luis-Fernando-Ribas](https://github.com/Luis-Fernando-Ribas)

---

Projeto pessoal de estudo, automação e personalização de ambientes Linux.