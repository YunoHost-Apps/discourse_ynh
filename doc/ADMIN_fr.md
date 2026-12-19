## Prise en charge multi-utilisateurs

![Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/login.png)

L'administrateur par défaut et les utilisateurs YunoHost doivent se connecter via LDAP :

* cliquez sur le bouton "avec LDAP"
* utilisez vos identifiants YunoHost

Lors de la désactivation de la connexion locale et d'autres services d'authentification, cliquez sur le bouton « Connexion » ou « Inscription » pour afficher directement la fenêtre contextuelle de connexion LDAP.

![Désactiver Local](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/disable_local.png)

![Popup de connexion LDAP](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/ldap_popup.png)

## Configuration

Utilisez le panneau d'administration de votre Discourse pour configurer cette application.

### Envoi des e-mails

Par défaut, Discourse envoie les e-mails via le serveur mail de YunoHost avec l'adresse `__APP__@__DOMAIN__`. Aucune configuration n'est nécessaire. Gardez cette adresse dans le réglage `notification_email` de Discourse, car le serveur mail refuse tout autre expéditeur pour ce compte.

### Configuration de "Répondre par e-mail"

Discourse envoie et reçoit les e-mails avec le même compte. La réponse par e-mail demande donc un utilisateur YunoHost dédié (par exemple `forum`).

1. Créez l'utilisateur sur votre domaine Discourse : `yunohost user create forum`. Ne lui donnez aucune permission d'application, car son mot de passe ouvre aussi le portail YunoHost.
2. Ajoutez à cet utilisateur deux alias mail : `notification@votre.domaine.tld` et `reply@votre.domaine.tld`. Le serveur mail distribue `reply+nimportequoi@` à `reply@`.
3. Dans la webadmin YunoHost, ouvrez Applications → Discourse → Panneau de configuration. Activez *Envoyer les e-mails en tant qu'utilisateur YunoHost dédié*, choisissez l'utilisateur et saisissez son mot de passe. Le mot de passe ne doit pas contenir d'apostrophe (`'`).
4. Dans l'administration de Discourse, réglez `notification_email` sur `notification@votre.domaine.tld` et `reply_by_email_address` sur `reply+%{reply_key}@votre.domaine.tld`.
5. Activez POP3 dans Dovecot (voir [ce fil](https://forum.yunohost.org/t/how-to-enable-pop3-in-yunohost/1662/2)), vérifiez avec `systemctl restart dovecot && dovecot -n` et ouvrez le port `995`.
6. Dans l'administration de Discourse, configurez la relève POP3 avec votre domaine YunoHost principal comme hôte, le port `995` avec SSL et les identifiants de l'utilisateur dédié. Voir [l'étape 5 de ce guide](https://meta.discourse.org/t/set-up-reply-via-email-support/14003).

Si vous changez plus tard le mot de passe de l'utilisateur dans YunoHost, changez-le aussi dans le panneau de configuration et dans les réglages POP3 de Discourse. Sinon Discourse n'envoie et ne reçoit plus d'e-mails.

Pour tester, utilisez « Envoyer un e-mail de test » dans `/admin/email` et regardez les onglets « Envoyé » et « Ignoré ». Les logs sont dans `__INSTALL_DIR__/discourse/log/production.log` et `/var/log/mail.log`. Un webmail comme [Roundcube](https://github.com/YunoHost-Apps/roundcube_ynh) permet de vérifier que l'utilisateur dédié reçoit bien le courrier.

### "Réponse par e-mail" et transfert de courrier

Si vous utilisez l'interface utilisateur d'administration de YunoHost pour configurer une adresse de transfert de courrier pour vos utilisateurs, vous risquez de rencontrer le problème selon lequel vos utilisateurs répondent par e-mail à partir de l'adresse e-mail transférée et le logiciel Discourse n'est pas capable de comprendre comment recevoir cet e-mail.

Par exemple, votre utilisateur a l'adresse e-mail "foo@myyunohostdomain.org" et tout le courrier est transféré à "foo@theirexternalmail.com". Discourse reçoit des réponses de `foo@theirexternalmail.com` mais ne peut pas comprendre comment les envoyer au compte utilisateur avec `foo@myyunohostdomain.org` configuré.

Pour corriger cela, vous pouvez ajouter manuellement une adresse e-mail secondaire dans le profil de l'utilisateur. Un correctif permet aussi d'utiliser comme adresse principale la première adresse de transfert, si elle existe : dans `Discourse > Plugins > LDAP`, remplacez la valeur du réglage `ldap_email` par `maildrop` au lieu de `email`.

Une autre solution consiste à utiliser les hooks utilisateur de YunoHost pour créer automatiquement les adresses secondaires.

Voici comment configurer une adresse e-mail secondaire pour un compte utilisateur :

```bash
cd /var/www/discourse/discourse
discourse_run() { sudo -u discourse env PATH="/opt/rbenv/versions/discourse/bin:$PATH" RAILS_ENV=production bash -c 'set -a; source ../discourse.env; set +a; exec "$@"' _ "$@"; }
discourse_run bin/rails c
UserEmail.create!(user: User.find_by_username("foo"), email: "foo@theirexternalmail.com")
```

### Intégration LDAP

* dans la pop-up de connexion, vous pouvez choisir "Se connecter avec LDAP" et utiliser vos identifiants YunoHost

![Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/login.png)

L'administrateur par défaut et les utilisateurs YunoHost doivent se connecter via LDAP :

* cliquez sur le bouton "avec LDAP"
* utilisez vos identifiants YunoHost

Lors de la désactivation de la connexion locale et d'autres services d'authentification, cliquez sur le bouton « Connexion » ou « Inscription » pour afficher directement la fenêtre contextuelle de connexion LDAP.

![Désactiver Local](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/disable_local.png)

![Popup de connexion LDAP](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/ldap_popup.png)

### Installer des plugins

```bash
cd /var/www/discourse/discourse
discourse_run() { sudo -u discourse env PATH="/opt/rbenv/versions/discourse/bin:$PATH" RAILS_ENV=production bash -c 'set -a; source ../discourse.env; set +a; exec "$@"' _ "$@"; }
discourse_run bin/rake --trace plugin:install repo=https://github.com/discourse/discourse-solved
discourse_run bin/rake --trace db:migrate
discourse_run bin/rake --trace assets:precompile
systemctl restart discourse
```
