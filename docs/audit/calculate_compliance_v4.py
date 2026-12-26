import json

RG = {
    "Fait": [
        "RG01","RG02","RG03","RG05","RG06","RG07","RG08","RG09","RG10","RG11",
        "RG12","RG13","RG14","RG15","RG16","RG17","RG18","RG19","RG20","RG21",
        "RG22","RG24","RG25","RG26","RG27","RG34"
    ],
    "Partiel": ["RG04","RG23","RG28","RG29","RG30","RG31","RG32","RG33"],
    "Manquant": [],
    "Non vérifié": []
}
F = {
    "Fait": ["F01","F02","F04","F05","F06","F07","F09","F10"],
    "Partiel": ["F03","F08","F11","F12","F13","F14","F15"],
    "Manquant": [],
    "Non vérifié": []
}
T = {
    "Fait": ["T1","T2","T3","T4","T5","T6","T7","T8","T9","T10"],
    "Partiel": [],
    "Manquant": [],
    "Non vérifié": []
}

weights = {"Fait":1.0,"Partiel":0.5,"Manquant":0.0,"Non vérifié":0.0}
total_score = 0.0
rows = []
for name, states in (("RG",RG),("F",F),("T",T)):
    counts = {k:len(v) for k,v in states.items()}
    score = sum(weights[k]*len(v) for k,v in states.items())
    total_score += score
    rows.append({"domain":name,"counts":counts,"total":sum(counts.values()),"score":score})
global_counts = {k:sum(len(states[k]) for states in (RG,F,T)) for k in ("Fait","Partiel","Manquant","Non vérifié")}
rows.append({"domain":"GLOBAL_RG_F_T","counts":global_counts,"total":59,"score":total_score,"percentage":round(total_score/59*100,2)})
print(json.dumps(rows,ensure_ascii=False,indent=2))
