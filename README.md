# VerityNow



Many of the problems we encounter with AI today may not be problems inherent to AI itself, but deficiencies in the underlying architecture through which humans, applications, and AI interact.

VerityNow is an implemented, domain-agnostic, path-oriented transactional data store designed to provide a shared foundation for collaboration between humans, applications, and AI.

## Architectural Foundation

**Path has meaning. Everything is a blob.**

VerityNow is built around a small set of architectural primitives:

- Meaningful hierarchical paths
- Immutable, content-addressed blobs
- Append-only version history
- Explicit transactions and atomic visibility
- Database-enforced concurrency control
- Intrinsic audit history and causal metadata
- Generic interfaces independent of business domains

AI is a participant, not the final authority.

Rather than repeatedly developing specialized infrastructure for different business domains, VerityNow shifts much of the architectural effort toward path design, business invariants, and domain-specific policies.

## Bring Your Own AI (BYOAI)

**Bring your own AI. Share knowledge. Collaborate through a common truth substrate.**

VerityNow enables independent AI systems, humans, and applications to discover, consume, and contribute knowledge through a shared, path-oriented transactional Store.

AI participants can operate in separate environments, using different models and providers, without requiring a centralized AI orchestrator.

![VerityNow Bring Your Own AI](byoai/VerityNow-BYOAI-Infographic.png)

[Explore the illustrated BYOAI presentation (PDF)](byoai/VerityNow-BYOAI-Presentation.pdf)

Shared knowledge consumption has been demonstrated with ChatGPT, Claude, and local Ollama models. Broader interoperability, reliability, and scalability remain subjects for continued evaluation.

**AI is a participant, not the final authority.**

## BYOAI — Empirical Observations

**The disparity between implemented functionality and realized AI capability.**

What can independently developed AI systems accomplish when given access to meaningful paths and a small set of domain-agnostic primitives?

In these experiments, ChatGPT and Claude discovered and consumed knowledge from the same VerityNow Store without explicit instructions to retrieve individual documents or a specialized conversation API.

### ChatGPT — Semantic knowledge discovery

Using ChatGPT Plus, the participant described navigating the knowledge hierarchy, selectively retrieving architectural documents and identifying the primitives needed to participate. The interface displays a working time of 16 seconds.

![ChatGPT participant observation](byoai/ChatGPT-Participant-Observation.png)

### Claude — Independent discovery and cross-participant evaluation

Using Claude Free, the participant described discovering an existing conversation, following references to authoritative knowledge and evaluating another AI participant's assertions. It also acknowledged an unsuccessful recursive retrieval and its associated capability restriction.

![Claude participant observation](byoai/Claude-Participant-Observation.png)

### Why this matters

The Store provides general-purpose primitives; participants compose higher-level capabilities through semantic discovery and interpretation. Native version history and causal metadata provide a foundation for examining persisted contributions as collaboration evolves.

These cropped screenshots preserve excerpts from the original experimental conversations. They document participant-reported behavior, not complete execution traces or controlled performance benchmarks. Sustained autonomous collaboration, comparative efficiency and large-scale behavior remain subjects for further investigation.

## Public Documentation

The following documents introduce the architecture, its design methodology, and its broader implications.

| Document | Description |
|---|---|
| [VerityNow](VerityNow_Public_Edition.pdf) | Architectural foundation, principles, and transactional guarantees. |
| [Path-Centric Design Guide](path-centric-design-guide%20%281%29.docx) | A practical business example demonstrating the methodology and comparing it with conventional relational design. |
| [Mini-WWW](Orthogonal_Truth_Substrate_and_AI_WWW_Complete_Guide-v3.pdf) | Shared truth and independent collaboration between humans, applications, and AI. |
| [Invitation to Collaborate](VerityNow_Invitation_to_Collaborate_Public.docx) | Research, technical evaluation, collaboration, and partnership opportunities. |

## Implementation Status

VerityNow is not merely a conceptual proposal.

A working implementation and demonstration applications already exist. The core Store implementation consists of approximately 10,500 lines of code.

The implementation is not yet publicly released.

## Research Opportunities

VerityNow provides a foundation for investigating:

- Persistent business context without repeated reconstruction
- Independent collaboration between AI, applications, and humans
- Experiential learning without modifying AI model weights
- Architectural governance and accountability
- Reduction of specialized infrastructure and agent orchestration complexity
- Domain-agnostic transactional coordination

These are opportunities for further investigation and independent evaluation.

## Invitation to Collaborate

My intention is to eventually establish VerityNow as an open-source foundation.

I welcome independent evaluation, technical scrutiny, constructive criticism, and collaboration.

I am also interested in engaging with researchers, software architects, database engineers, AI developers, and organizations interested in evaluating and supporting this work.

Readers are encouraged to share these documents within their technical, academic, and professional communities for independent evaluation and discussion.

## Copyright and Sharing

Copyright © 2026 Rodel Viado. All rights reserved.

Permission is granted to share and redistribute these public documents in their original, unmodified form, with attribution to the author.

This permission does not extend to unpublished source code, confidential implementation materials, or other non-public intellectual property.
