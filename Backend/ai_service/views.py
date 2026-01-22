from django.shortcuts import render
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
import json
from transformers import pipeline

# Charger un modèle de génération de texte
generator = pipeline('text-generation', model='EleutherAI/gpt-neo-125M')  

@csrf_exempt
def plan_sprint(request):
    if request.method == "POST":
        data = json.loads(request.body)
        backlog = data.get("backlog", "")
        prompt = f"Organize the following tasks into a sprint plan: {backlog}"
        result = generator(prompt, max_length=200)[0]['generated_text']
        return JsonResponse({"suggested_plan": result})
    return JsonResponse({"error": "POST request required"})

# Create your views here.
