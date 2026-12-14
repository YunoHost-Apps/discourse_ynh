## Prise en charge multi-utilisateurs

![Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/login.png)

L'administrateur par défaut et les utilisateurs YunoHost doivent se connecter via LDAP :

* cliquez sur le bouton "avec LDAP"
* utilisez vos identifiants YunoHost

Lors de la désactivation de la connexion locale et d'autres services d'authentification, cliquez sur le bouton « Connexion » ou « Inscription » pour afficher directement la fenêtre contextuelle de connexion LDAP.

![Désactiver Local](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/disable_local.png)

![Popup de connexion LDAP](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/ldap_popup.png)

## Configuration

Utilisez le panneau d'administration de votre Discourse pour configurer cette application, ainsi que, en option, le **panneau de configuration** YunoHost (webadmin → Applications → Discourse → Panneau de configuration) pour les identifiants SMTP utilisés pour l'envoi des e-mails.

### Configuration de "Répondre par e-mail"

* Vous devez créer un utilisateur YunoHost dédié pour Discourse dont la boîte aux lettres sera utilisée par l'application Discourse. Vous pouvez le faire avec `yunohost user create forum`, par exemple. Vous devez vous assurer que l'adresse e-mail est configurée pour être sur votre domaine Discourse.

* Si vous souhaitez uniquement envoyer des notifications sans la fonction « Répondre par e-mail », l'envoi des e-mails ne demande aucune configuration supplémentaire. Discourse passe par le serveur mail de YunoHost avec l'adresse `__APP__@__DOMAIN__`. Gardez cette adresse dans le réglage `notification_email`, car le serveur mail refuse les autres expéditeurs pour cette application.

* Pour envoyer avec une autre adresse via ce compte par défaut (par exemple `noreply@votre.domaine.tld`), définissez les réglages `mail_user` et/ou `mail_domain` de l'application, puis mettez l'application à jour pour que YunoHost mette à jour la liste des expéditeurs autorisés du serveur mail, et indiquez la nouvelle adresse dans le réglage `notification_email` de l'administration de Discourse :

    ```bash
    yunohost app setting __APP__ mail_user -v noreply
    yunohost app upgrade __APP__ --force
    ```

    Ces deux réglages ne concernent que le compte par défaut. Dès que les identifiants SMTP du panneau de configuration sont renseignés, Discourse envoie en tant que cet utilisateur YunoHost, avec ses propres adresses et alias.

* Pour activer « Répondre par e-mail », utilisez l'utilisateur YunoHost dédié pour SMTP et POP3. Vous pouvez utiliser des adresses différentes pour les notifications et les réponses (par exemple `notification@votre.domaine.tld` et `reply+%{reply_key}@votre.domaine.tld`), mais la boîte mail et les alias doivent appartenir au même utilisateur YunoHost que le compte SMTP.

* Renseignez les identifiants de l'utilisateur dédié dans le **panneau de configuration** de l'application (section *Identifiants SMTP*) :
    * *Nom d'utilisateur SMTP* : le nom d'utilisateur YunoHost de l'utilisateur dédié, p. ex. `forum` ;
    * *Mot de passe SMTP* : le mot de passe YunoHost de cet utilisateur.

    YunoHost garde une copie de ce mot de passe dans les réglages de l'application. Si vous changez le mot de passe de l'utilisateur dans YunoHost, changez-le aussi dans le panneau de configuration (et dans les réglages POP3 de Discourse), sinon Discourse n'envoie plus d'e-mails. Comme ce mot de passe ouvre aussi le portail YunoHost, ne donnez à cet utilisateur aucune autre permission d'application.

* Dans l'interface d'administration de Discourse, définissez `notification_email` (p. ex. `notification@votre.domaine.tld`) et `reply_by_email_address` (p. ex. `reply+%{reply_key}@votre.domaine.tld`) comme indiqué ci-dessus. Les deux adresses doivent être des alias mail de cet utilisateur YunoHost : ajoutez `notification@votre.domaine.tld` et `reply@votre.domaine.tld` (le serveur mail distribue `reply+nimportequoi@` à `reply@`).

* Vous devez activer la configuration Pop3 pour Dovecot. Voir [ce fil](https://forum.yunohost.org/t/how-to-enable-pop3-in-yunohost/1662/2) pour savoir comment procéder. Vous pouvez valider votre configuration avec `systemctl restart dovecot && dovecot -n`. N'oubliez pas d'ouvrir les ports dont vous avez besoin ('995' est la valeur par défaut). Vous pouvez valider cela avec `nmap -p 995 yunohostdomain.org`.

* Vous devez ensuite configurer le sondage Pop3 dans l'interface d'administration de Discourse, en utilisant votre domaine YunoHost principal comme hôte, le port `995` avec SSL, et les identifiants de l'utilisateur dédié. Veuillez consulter [ce commentaire](https://meta.discourse.org/t/set-up-reply-via-email-support/14003) (étape 5) pour plus de détails.

Vous devriez maintenant pouvoir commencer à tester. Essayez d'utiliser le `/admin/email` « Envoyer un e-mail de test », puis affichez les onglets « Envoyé » ou « Ignoré », etc. Vous devriez voir un rapport sur ce qui s'est passé avec l'e-mail. Vous pouvez également regarder dans `__INSTALL_DIR__/discourse/log/production.log` ainsi que `/var/log/mail.log`. Vous devriez peut-être également utiliser [Rainloop](https://github.com/YunoHost-Apps/rainloop_ynh) ou une autre application client de messagerie YunoHost pour tester rapidement que votre utilisateur et l'utilisateur YunoHost Discourse dédié (`forum@...`) reçoivent bien du courrier.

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
