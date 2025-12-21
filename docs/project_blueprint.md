### Program Overview
**Recon API** is an autonomous **Deep Research Agent** built on **Rails 8**. Its primary function is to accept complex natural language queries, navigate the web to gather information, and synthesize comprehensive reports.

Unlike a simple chatbot that relies solely on pre-trained knowledge, Recon API actively investigates the internet in real-time. It uses a **Local LLM (Llama 3.1)** to reason, plan, and execute a research strategy, mimicking a human researcher's workflow.

### The "Deep Research" Workflow
The application operates on an **Autonomous Agentic Architecture**. Instead of a rigid, pre-defined script, it uses a **Tool-Use (Function Calling)** loop.

1.  **Goal Ingestion**
    *   The user provides a high-level query (e.g., *"What are the latest developments in solid-state batteries?"*).
    *   The **Orchestrator** initializes the agent with this goal.

2.  **The Reasoning Loop (Observe -> Decide -> Act)**
    *   **Thought:** The Agent analyzes the current state and decides what information is missing.
    *   **Action:** It selects a tool from its `ToolBelt`:
        *   `google_search`: High-precision searches for official entities or news.
        *   `searxng_search`: Broad searches for diverse sources or documents.
        *   `visit_page`: Browsing specific URLs to read the full text content (using Headless Chrome).
    *   **Observation:** The tool executes and returns raw data (search snippets or page text).
    *   **Refinement:** The Agent reads the data and decides if it needs to search more, follow a link, or if it has enough information to answer.

3.  **Synthesis & Reporting**
    *   Once the Agent is satisfied (or reaches the maximum turn limit), it synthesizes all gathered information into a structured **Markdown Report**.
    *   The result is logged to the database for audit and historical reference.

### Technical Architecture (Rails 8 Native)
The system is designed for modularity, privacy, and local execution.

*   **Brain:** Uses a **Local LLM (Llama 3.1)** via an OpenAI-compatible API to drive the logic. It is stateless and privacy-focused.
*   **Eyes:** Uses **Ferrum (Headless Chrome)** to browse modern, JavaScript-heavy websites and extract readable text.
*   **Ears (Search):** Connects to **SearXNG** (locally hosted) and **Google Custom Search** to find information.
*   **Memory:** Uses **PostgreSQL** to store the full logs of the agent's thought process (`ReconnaissanceLog`), allowing for debugging and replayability.

### Primary Objectives
1.  **Autonomy:** The system determines *how* to solve a problem, not just *what* to do.
2.  **Veracity:** By visiting pages and reading source text, the agent reduces hallucinations common in pure LLM responses.
3.  **Simplicity:** A single API endpoint (`POST /recon`) exposes the power of a complex research team.

---

Here are the UML diagrams representing the **Deep Research Architecture**.

### 1. Sequence Diagram (The Research Loop)
This diagram illustrates how the Orchestrator loops between the LLM and the Tools until the research is complete.

```mermaid
sequenceDiagram
    autonumber
    participant C as Client
    participant API as ReconController
    participant O as AutonomousOrchestrator
    participant LLM as LocalLlmClient
    participant Tool as Tools (Google/SearXNG/Visit)
    participant DB as Database (Logs)

    C->>API: POST /recon (Query)
    API->>O: call(query)
    
    loop Research Cycle (Max 8 Turns)
        O->>LLM: Chat(History + Tools)
        
        alt LLM Decides to Use Tool
            LLM-->>O: Tool Call (e.g., searxng_search)
            O->>Tool: Execute(args)
            Tool-->>O: Result (Search Snippets / Page Text)
            O->>O: Append Result to History
        else LLM Decides to Answer
            LLM-->>O: Final Answer (Report)
            O->>DB: Save Log & Report
            O-->>API: Success Result
        end
    end
    
    API-->>C: JSON Response (Report + Logs)
```

---

### 2. Class Diagram (The Code Blueprint)
This diagram shows the modular structure of the tools and the central orchestration logic.

```mermaid
classDiagram
    %% Core Controller and Manager
    class ReconController {
        +create()
    }
    class AutonomousOrchestrator {
        -goal: String
        -logs: Array
        +call()
        -execute_tool()
    }

    %% Tooling Layer
    namespace Tools {
        class BaseTool {
            +definition()
            +call()
        }
        class GoogleSearchTool {
            +call(query)
        }
        class SearxngSearchTool {
            +call(query)
        }
        class VisitPageTool {
            +call(url)
        }
    }

    %% Infrastructure & Services
    class LocalLlmClient {
        +chat_with_tools()
    }
    class WebSearchService {
        +search()
        +fetch_page_content()
    }
    class GoogleCustomSearchService {
        +search()
    }

    %% Models
    class ReconnaissanceLog {
        +query: String
        +report: Text
        +logs: JSONB
        +method: String
    }

    %% Relationships
    ReconController --> AutonomousOrchestrator : Invokes
    
    AutonomousOrchestrator --> LocalLlmClient : Consults
    AutonomousOrchestrator --> Tools.BaseTool : Loads
    
    Tools.GoogleSearchTool --|> Tools.BaseTool : Inherits
    Tools.SearxngSearchTool --|> Tools.BaseTool : Inherits
    Tools.VisitPageTool --|> Tools.BaseTool : Inherits

    Tools.GoogleSearchTool ..> GoogleCustomSearchService : Uses
    Tools.SearxngSearchTool ..> WebSearchService : Uses
    Tools.VisitPageTool ..> WebSearchService : Uses (Ferrum)
    
    AutonomousOrchestrator --> ReconnaissanceLog : Persists Result
```
```