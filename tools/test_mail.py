"""Diagnostic SMTP pour MAISON AUREL (Spring Boot + PostgreSQL).
Lit application/.env sans jamais afficher les secrets.
Usage : python tools/test_mail.py destinataire@exemple.com
"""
import os
import smtplib
import ssl
import sys
from email.message import EmailMessage


def load_env(path):
    cfg = {}
    if not os.path.isfile(path):
        return cfg
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            cfg[k.strip()] = v.strip().strip('"').strip("'")
    return cfg


def main():
    if len(sys.argv) < 2:
        sys.exit("Usage : python tools/test_mail.py destinataire@exemple.com")
    to = sys.argv[1]
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    cfg = load_env(os.path.join(root, "application", ".env"))

    host = cfg.get("SMTP_HOST", "")
    port = int(cfg.get("SMTP_PORT", "587") or 587)
    user = cfg.get("SMTP_USERNAME") or cfg.get("SMTP_USER", "")
    pwd = cfg.get("SMTP_PASSWORD", "")
    sender = cfg.get("SMTP_SENDER") or cfg.get("SMTP_FROM") or user
    use_ssl = cfg.get("SMTP_SSL", "false").lower() == "true" or port == 465
    use_tls = cfg.get("SMTP_STARTTLS", "true").lower() == "true" and not use_ssl

    if not host or not sender:
        sys.exit("ECHEC : SMTP_HOST ou SMTP_SENDER manquant dans application/.env")

    print(f"Test SMTP vers {to} via {host}:{port} ({'SSL' if use_ssl else 'STARTTLS' if use_tls else 'plain'})")
    msg = EmailMessage()
    msg["Subject"] = "MAISON AUREL — Test SMTP"
    msg["From"] = f"MAISON AUREL <{sender}>"
    msg["To"] = to
    msg.set_content("Si vous lisez ce message, la configuration SMTP de MAISON AUREL fonctionne.")
    msg.add_alternative(
        "<h2>MAISON AUREL</h2><p>Si vous lisez ce message, la configuration SMTP fonctionne.</p>",
        subtype="html",
    )

    ctx = ssl.create_default_context()
    try:
        if use_ssl:
            srv = smtplib.SMTP_SSL(host, port, timeout=15, context=ctx)
        else:
            srv = smtplib.SMTP(host, port, timeout=15)
            srv.ehlo()
            if use_tls:
                srv.starttls(context=ctx)
                srv.ehlo()
        if user:
            srv.login(user, pwd)
        srv.send_message(msg)
        srv.quit()
        print("OK : message accepte par le serveur SMTP.")
    except Exception as exc:
        print(f"ECHEC : {type(exc).__name__} — {exc}")
        sys.exit(1)


if __name__ == "__main__":
    main()
