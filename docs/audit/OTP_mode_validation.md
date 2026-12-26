# Mode OTP de validation

`OTP_MODE` vaut `smtp` par défaut. Dans ce mode, le backend exige `SMTP_HOST` et `SMTP_SENDER`, puis envoie réellement le code. Une erreur SMTP est retournée explicitement; elle ne bascule pas silencieusement en mode log.

Pour une base et un serveur de validation isolés uniquement, définir explicitement `OTP_MODE=log`. Le code est alors écrit dans les journaux du backend, la réponse API expose `mode_otp: "log"` et les pages de vérification indiquent qu'aucun e-mail n'a été envoyé. Le code n'est jamais retourné dans la réponse API. Il reste haché dans `code_otp` et conserve sa durée de validité et ses limites d'essais.

Le mode log divulgue nécessairement le code à toute personne ayant accès aux journaux. Ne pas l'utiliser en production; ne pas publier ou joindre les journaux de validation sans en retirer les codes OTP. Le mode SMTP reste le seul mode par défaut.

## Lancement de démonstration isolée (PowerShell)

Après avoir préparé une base de validation vide dédiée et y avoir appliqué les scripts `db/01` à `db/07`, depuis la racine du dépôt :

```powershell
$env:SERVER_PORT = "8083"
$env:DB_NAME = "nom_de_votre_base_validation"
$env:OTP_MODE = "log"
$env:PAYMENT_GATEWAY = "simulated"
Set-Location .\backend
mvn spring-boot:run
```

Le nom de base est un exemple à remplacer par une base de validation, jamais par `maison_aurel`. Le mode `log` affiche l'OTP uniquement dans les journaux locaux; ne partagez pas ces journaux et arrêtez le serveur de démonstration après les essais. Aucun courriel n'est envoyé dans ce mode, et le paiement reste simulé.
