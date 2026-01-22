from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import Optional
import os
import json

from openai import OpenAI

client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))

app = FastAPI(title="Todo AI Agent")


class TaskIn(BaseModel):
    id: int
    title: str
    description: Optional[str] = None
    status: str
    priority: str


class PrioritySuggestionRequest(BaseModel):
    task: TaskIn
    context: Optional[str] = None


class PrioritySuggestionResponse(BaseModel):
    priority: str
    explanation: str


@app.post("/suggest/priority", response_model=PrioritySuggestionResponse)
def suggest_priority(data: PrioritySuggestionRequest):
    if not os.getenv("OPENAI_API_KEY"):
        raise HTTPException(status_code=500, detail="OPENAI_API_KEY is not set")

    prompt = f"""
You are an agile assistant.
Suggest the best priority (low, med, high) for this task.

Task:
Title: {data.task.title}
Description: {data.task.description}
Status: {data.task.status}
Current priority: {data.task.priority}

Return STRICT JSON only:
{{"priority":"low|med|high","explanation":"..."}}
"""

    try:
        resp = client.chat.completions.create(
            model="gpt-4o-mini",
            messages=[{"role": "user", "content": prompt}],
            temperature=0.2,
        )
        content = resp.choices[0].message.content.strip()

        # sometimes model returns ```json ... ```
        content = content.replace("```json", "").replace("```", "").strip()

        result = json.loads(content)

        pr = result.get("priority", "").strip().lower()
        if pr not in ["low", "med", "high"]:
            pr = "med"

        return PrioritySuggestionResponse(
            priority=pr,
            explanation=result.get("explanation", "").strip()
        )

    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
