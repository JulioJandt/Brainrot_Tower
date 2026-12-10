# Instalação (uma vez só)

## 1. Rokit + ferramentas (PowerShell, na pasta do projeto)
```powershell
# baixar e instalar o Rokit (gerenciador de ferramentas Roblox)
Invoke-WebRequest https://github.com/rojo-rbx/rokit/releases/download/v1.2.0/rokit-1.2.0-windows-x86_64.zip -OutFile $env:TEMP\rokit.zip
Expand-Archive $env:TEMP\rokit.zip $env:TEMP\rokit -Force
& $env:TEMP\rokit\rokit.exe self-install
# feche e reabra o terminal, depois:
cd C:\Users\zuioj\dev\brainrot-td
rokit add rojo-rbx/rojo
rokit add lune-org/lune
rokit add JohnnyMorganz/StyLua
rokit add Kampfkarren/selene
rokit install
```

## 2. Plugin Rojo no Studio
`rojo plugin install` (ou instale "Rojo" pela loja de plugins do Studio).

## 3. Rodar
1. Studio: crie um place "Baseplate" e salve. Publique-o no Roblox (File → Publish) — é o backup/versão do mapa.
2. Terminal: `rojo serve` na pasta do projeto.
3. Studio: plugin Rojo → Connect. O código do VS Code aparece no Studio.

## 4. Studio MCP (Claude enxergar/testar o Studio)
1. Studio → Assistant → menu ⋯ → Manage MCP Servers → ligar "Enable Studio as MCP server".
2. Em MCP Servers, "Quick connect" → Claude Code. Reinicie o Claude Code e confira com `/mcp`.
   Manual, se falhar: `claude mcp add --transport stdio Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`

Segurança do MCP:
- O MCP consegue rodar código no Studio aberto: deixe aberto só o place deste projeto enquanto usa.
- Não aprove "always allow" para ferramentas que executam código; aprove caso a caso.
- Publicar o jogo é sempre manual, feito por você.
- Ative verificação em 2 etapas na conta Roblox e nunca cole cookies ou senhas no chat.
