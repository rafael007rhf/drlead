# DRLEAD AI — CLAUDE.md
## Briefing para o Claude Code

---

## O QUE É ESTE PROJETO

DrLead AI é um **sistema de conversão comercial** para incorporadoras.
Não é um chatbot. É um motor conversacional com máquina de estados que usa IA como engine de linguagem dentro de cada estado.

**Objetivo único:** transformar leads recebidos pelo WhatsApp em visitas agendadas ao decorado, entregando ao corretor humano um lead quente com resumo e ganchos de venda.

---

## STACK DEFINITIVA

| Camada | Tecnologia |
|--------|-----------|
| Backend | NestJS 10 + TypeScript |
| ORM | Prisma 5 + PostgreSQL 15 |
| Cache / Sessão / Filas | Redis 7 + BullMQ |
| IA | Claude Sonnet (claude-sonnet-4-6) via @anthropic-ai/sdk |
| WhatsApp | 360dialog API v2 |
| CRM do piloto | Trello API |
| Frontend | Next.js 14 (App Router) + Tailwind + shadcn/ui |
| Auth | NextAuth.js v4 |
| Deploy | Render (managed Postgres + Redis + Web Services) |

---

## ESTRUTURA DE PASTAS

```
drlead/
├── CLAUDE.md                  ← este arquivo
├── docker-compose.yml         ← Postgres + Redis local
├── backend/                   ← NestJS
│   ├── prisma/
│   │   └── schema.prisma
│   └── src/
│       ├── main.ts
│       ├── app.module.ts
│       ├── config/
│       └── modules/
│           ├── whatsapp/      ← webhook 360dialog + envio
│           ├── conversational/← máquina de estados (CORE)
│           │   └── states/    ← um arquivo por estado
│           ├── ai/            ← Claude + guardrails
│           │   └── prompts/   ← system prompt builder
│           ├── leads/         ← CRUD + eventos + LGPD
│           ├── trello/        ← cards + webhook
│           ├── empreendimento/← knowledge base do produto
│           └── dashboard/     ← KPIs (Fase 2)
└── frontend/                  ← Next.js (Sprint 5+)
```

---

## ARQUITETURA — MÁQUINA DE ESTADOS

O core do produto. **Nunca use agente autônomo aqui — a máquina de estados é explícita e auditável.**

```
INICIO → COLETA_NOME → DESCOBERTA → QUALIFICACAO
       → CLASSIFICACAO (interno, sem msg)
       → AGENDAMENTO (quente) | FOLLOWUP (morno) | ENCERRAMENTO_FRIO (frio)
       → HANDOFF
```

**Como funciona por turno:**
1. Webhook recebe msg → verifica idempotência por `waMessageId`
2. Verifica `lead.aiAtivo` — se false, IA está pausada (corretor assumiu)
3. Adquire lock Redis por telefone (evita race condition)
4. Estado atual processa a mensagem
5. LLM gera resposta + extrai dados (bloco `---DADOS---` embutido)
6. `parsearResposta` separa a resposta limpa do JSON de dados
7. Guardrails verificam a resposta antes de enviar
8. Resposta vai para o lead; estado avança

---

## SCHEMA PRISMA (referência rápida)

Modelos principais: `Lead`, `Conversa`, `Qualificacao`, `ResumoIA`, `EventoFunil`, `Usuario`, `Empreendimento`.

Campos críticos:
- `Lead.aiAtivo: Boolean` — false quando corretor assume; IA não responde
- `Lead.consentidoEm: DateTime?` — LGPD: timestamp do consentimento
- `Conversa.waMessageId: String? @unique` — idempotência do webhook
- `Empreendimento` — knowledge base do produto (1 no MVP)

---

## O SYSTEM PROMPT E O PADRÃO DE EXTRAÇÃO

O LLM recebe um `systemPrompt` dinâmico (buildado em `src/modules/ai/prompts/system.prompt.ts`) com:
- Persona (Sofia, assistente virtual)
- Guardrails inegociáveis
- Estado atual + objetivo + próximo campo a coletar
- Dados já coletados
- FAQ do empreendimento

O LLM retorna a resposta ao lead **mais** um bloco de extração:
```
[resposta natural ao lead]

---DADOS---
campo: valor extraído
---FIM---
```

O `ConversationalService.parsearResposta()` separa os dois antes de enviar.

---

## GUARDRAILS (NUNCA VIOLAR)

Implementados no `GuardrailsService` — rodam após o LLM, antes de enviar:

1. **Nunca compromete preço** como valor fixo — usa faixa pública + defere ao corretor
2. **Nunca promete aprovação de financiamento**
3. **Nunca pede CPF, renda ou pergunta sobre restrição de crédito**
4. **Nunca inventa informação técnica** — anota para o corretor
5. **Sempre escala para humano** se lead pedir ou reclamar

---

## LGPD — PONTOS CRÍTICOS

- A incorporadora é **controladora**; DrLead é **operador**
- Consentimento é coletado em `QualificacaoState` (campo `_consentimento`) e persistido em `Lead.consentidoEm`
- **Nunca coletamos** CPF, renda, "nome sujo" — mitigação por design
- `LeadsService.excluirDadosPessoais()` deve existir para direito de exclusão

---

## INTEGRAÇÕES

### WhatsApp (360dialog)
- Inbound: webhook POST em `/webhook/360dialog`
- Responder 200 **imediatamente**, processar async
- Outbound: POST `https://waba.360dialog.io/v1/messages`
- Follow-up fora da janela de 24h: **obrigatório usar template aprovado**

### Trello
- Card criado automaticamente quando lead é classificado
- Movido pelo sistema via API conforme estado avança
- `VISITA_AGENDADA` pode ser movida pelo corretor → webhook Trello registra `EventoFunil`
- `Lead.aiAtivo = false` quando corretor assume o card

### Claude API
- Modelo: `claude-sonnet-4-6`
- Prompt caching: habilitar no system prompt (90% off em cache hits)
- Histórico: últimas 8 mensagens no contexto
- Roteamento: Haiku para extrações simples, Sonnet para linguagem natural

---

## VARIÁVEIS DE AMBIENTE (.env)

```
DATABASE_URL="postgresql://drlead:drlead@localhost:5432/drlead"
REDIS_URL="redis://localhost:6379"
ANTHROPIC_API_KEY="sk-ant-..."
DIALOG360_API_KEY="..."
DIALOG360_PHONE_NUMBER_ID="..."
TRELLO_API_KEY="..."
TRELLO_TOKEN="..."
TRELLO_BOARD_ID="..."
TRELLO_LIST_NOVOS="..."
TRELLO_LIST_QUALIFICACAO="..."
TRELLO_LIST_QUENTE="..."
TRELLO_LIST_MORNO="..."
TRELLO_LIST_FRIO="..."
TRELLO_LIST_VISITA_AGENDADA="..."
PORT=3001
NODE_ENV=development
```

---

## CONVENÇÕES DE CÓDIGO

- **TypeScript strict** — sem `any` implícito
- **Injeção de dependência** via NestJS DI — sem instanciação manual
- **Nunca lógica de negócio no Controller** — só no Service
- **Sempre try/catch** em chamadas externas (Claude, 360dialog, Trello)
- **Retry com exponential backoff** em chamadas de API críticas
- **Logs estruturados** — usar `Logger` do NestJS, não `console.log`
- **Variáveis de ambiente** sempre via `ConfigService` — nunca `process.env` direto no código
- **Migrations** sempre nomeadas descritivamente: `--name add_ai_ativo_consentimento`

---

## O QUE NÃO FAZER

- ❌ Não usar agente autônomo (LangChain agent, LangGraph) — a máquina de estados é explícita
- ❌ Não comprometer preço/prazo/condição no roteiro — guardrail deve bloquear
- ❌ Não pedir CPF/renda no fluxo — coleta por proxies (forma de pagamento, entrada, crédito)
- ❌ Não processar mensagem sem verificar `waMessageId` (idempotência)
- ❌ Não processar se `lead.aiAtivo === false`
- ❌ Não hardcodar IDs de lista do Trello — sempre via env
- ❌ Não commitar `.env` ou segredos
- ❌ Não instanciar `Anthropic` fora do `ClaudeProvider`
- ❌ Não começar o frontend antes do Sprint 3 (WhatsApp funcionando)

---

## SPRINTS

| Sprint | Foco | Critério de conclusão |
|--------|------|-----------------------|
| 0 | Setup: repo, Docker, NestJS, Prisma, migrations | `prisma studio` abre com as tabelas |
| 1 | Motor conversacional: estados INICIO→QUALIFICACAO + Claude | Conversa simulada percorre todos os estados |
| 2 | Classificação + Agendamento + Handoff + Guardrails | Lead quente recebe handoff com resumo |
| 3 | WhatsApp 360dialog (webhook + envio) | Mensagem real do celular chega e recebe resposta |
| 4 | Trello: criar card, mover, webhook | Lead qualificado vira card automaticamente |
| 5 | Frontend: lista de leads + detalhe + KPIs + auth | Dashboard com login mostrando leads reais |
| 6 | Deploy Render + testes com cliente piloto | Sistema em produção com lead real |

**Agora estamos no Sprint 0.**

---

## DOCUMENTOS DE REFERÊNCIA

Todos em `/docs` (copiar pra lá se quiser ter no repo):
- `DRLEAD-Escopo-MVP.md` — escopo completo e roadmap
- `DRLEAD-Miolo-Conversacional.md` — roteiro original (estratégico)
- `DRLEAD-Fluxo-Conversacional-Tech.md` — fluxo adaptado ao código ← **principal referência**
- `DRLEAD-Plano-Tecnico.md` — arquitetura e decisões técnicas
- `DRLEAD-Fundamentos-Negocio.md` — modelo de negócio
- `DRLEAD-Mercado-e-Concorrencia.md` — mercado e concorrentes
- `DRLEAD-Unit-Economics.xlsx` — planilha de custos