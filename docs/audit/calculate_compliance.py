import json

RG = {
    "Fait": [
        "RG01","RG02","RG05","RG06","RG08","RG11","RG13","RG14","RG16","RG17",
        "RG18","RG19","RG20","RG21","RG22","RG24","RG25","RG26"
    ],
    "Partiel": [
        "RG03","RG04","RG07","RG09","RG10","RG12","RG15","RG23","RG27","RG28",
        "RG29","RG30","RG31","RG32","RG33","RG34"
    ],
    "Manquant": [],
    "Non vérifié": []
}

F = {
    "Fait": ["F01","F02","F05","F06","F07","F08","F09","F10"],
    "Partiel": ["F03","F04","F11","F12","F13","F14","F15"],
    "Manquant": [],
    "Non vérifié": []
}

T = {
    "Fait": ["T1","T2","T3","T4","T5","T6","T7","T8","T9","T10"],
    "Partiel": [],
    "Manquant": [],
    "Non vérifié": []
}

weights = {"Fait": 1.0, "Partiel": 0.5, "Manquant": 0.0, "Non vérifié": 0.0}

def count(states):
    result = {name: len(items) for name, items in states.items()}
    total = sum(result.values())
    score = sum(weights[name] * len(items) for name, items in states.items())
    return result, total, score

output = []
grand_score = 0.0
grand_total = 0
for label, states in (("RG", RG), ("F", F), ("T", T)):
    counts, total, score = count(states)
    grand_score += score
    grand_total += total
    output.append({
        "domain": label,
        "counts": counts,
        "total": total,
        "score": round(score, 2)
    })

output.append({
    "domain": "GLOBAL_RG_F_T",
    "counts": {
        "Fait": sum(len(x["Fait"]) for x in (RG,F,T)),
        "Partiel": sum(len(x["Partiel"]) for x in (RG,F,T)),
        "Manquant": sum(len(x["Manquant"]) for x in (RG,F,T)),
        "Non vérifié": sum(len(x["Non vérifié"]) for x in (RG,F,T)),
    },
    "total": grand_total,
    "score": round(grand_score, 2),
    "percentage": round(grand_score / grand_total * 100, 2)
})

print(json.dumps(output, ensure_ascii=False, indent=2))
