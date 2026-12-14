## Multi-user support

Supported, with LDAP (no SSO).

![Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/login.png)

Default administrator and YunoHost users must login using LDAP:

* click on the "with LDAP" button
* use your YunoHost credentials

When disabling Local Login and other authentication services, clicking the `Login` or `Sign Up` button will directly bring up the LDAP Login popup.

![Disable Local](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/disable_local.png)

![LDAP Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/ldap_popup.png)

## Configuration

Use the admin panel of your Discourse to configure this app, and optionally the YunoHost **config panel** (webadmin → Applications → Discourse → Config panel) for the SMTP credentials used to send emails.

### Configuring "Reply-By-Email"

* You should create a dedicated YunoHost user for Discourse whose mailbox will be used by the Discourse application. You can do this with `yunohost user create forum`, for example. You should ensure that the email address is configured to be on your Discourse domain.

* If you only need to send notifications without the reply-by-email feature, outgoing email needs no additional setup. Discourse sends through the YunoHost mail server as `__APP__@__DOMAIN__`. Keep that address in the `notification_email` setting, as the mail server refuses other senders for this app.

* To send as another address with this default account (for example `noreply@your.domain.tld`), set the `mail_user` and/or `mail_domain` app settings, then upgrade the app so YunoHost updates the mail server's list of allowed senders, and set `notification_email` to the new address in the Discourse admin:

    ```bash
    yunohost app setting __APP__ mail_user -v noreply
    yunohost app upgrade __APP__ --force
    ```

    These two settings only apply to the default account. Once the config panel's SMTP credentials are filled in, Discourse sends as that YunoHost user and its own addresses and aliases.

* To enable "Reply-By-Email", use the dedicated YunoHost user for SMTP and POP3. You can use different addresses for notifications and replies (for example `notification@your.domain.tld` and `reply+%{reply_key}@your.domain.tld`), but the mailbox and aliases must belong to the same YunoHost user as the SMTP account.

* Fill in the dedicated user's credentials in the app's **config panel** (section *SMTP credentials*):
    * *SMTP username*: the YunoHost username of the dedicated user, e.g. `forum`;
    * *SMTP password*: the YunoHost password of that user.

    YunoHost keeps a copy of this password in the app settings. If you change the user's password in YunoHost, update it in the config panel too (and in the Discourse POP3 settings), or Discourse stops sending emails. Since this password also opens the YunoHost portal, give this user no other app permissions.

* In the Discourse admin interface, set `notification_email` (e.g. `notification@your.domain.tld`) and `reply_by_email_address` (e.g. `reply+%{reply_key}@your.domain.tld`) as described above. Both addresses must be mail aliases of that YunoHost user: add `notification@your.domain.tld` and `reply@your.domain.tld` (the mail server delivers `reply+anything@` to `reply@`).

* You must enable the Pop3 configuration for Dovecot. See [this thread](https://forum.yunohost.org/t/how-to-enable-pop3-in-yunohost/1662/2) on how to do that. You can validate your configuration with `systemctl restart dovecot && dovecot -n`. Don't forget to open the ports you need (`995` is the default). You can validate that with `nmap -p 995 yunohostdomain.org`.

* You should then configure the Pop3 polling in the Discourse admin interface, using your main YunoHost domain as the host, port `995` with SSL, and the dedicated user's credentials. Please see [this comment](https://meta.discourse.org/t/set-up-reply-via-email-support/14003) (step 5) for details.

You should now be able to start testing. Try using the `/admin/email` "Send Test Email" and then view the "Sent" or "Skipped" etc. tabs. You should see a report on what happened with the email. You may also want to look in `__INSTALL_DIR__/discourse/log/production.log` as well as `/var/log/mail.log`. You should perhaps also use [Rainloop](https://github.com/YunoHost-Apps/rainloop_ynh) or another YunoHost email client application to quickly test that both your user and the dedicated YunoHost Discourse user (`forum@...`) are receiving mail.

### "Reply-By-Email" and mail forwarding

If you use the administration UI in YunoHost to setup a mail forwarding address for your users then you may face the problem whereby your users are replying by email from the forwarded email address and the Discourse software is not able to understand how to receive that email.

For example, your user has email address `foo@myyunohostdomain.org` and all mail is forwarded to `foo@theirexternalmail.com`. Discourse receives replies from `foo@theirexternalmail.com` but cannot understand how to deliver this to the user account with `foo@myyunohostdomain.org` configured.

To fix this you can manually add secondary email address on the user profile. We have also created a patch to allow you to define the first forward mail address if exists as primary. To activate this, go in `Discourse > Plugins > LDAP` and change `ldap_email` settings value to `maildrop` instead of `email`

Another solution could be to use yunohost user hooks to create secondary emails automatically.

Here's how to setup a secondary mail address for a user account:

```bash
cd /var/www/discourse/discourse
discourse_run() { sudo -u discourse env PATH="/opt/rbenv/versions/discourse/bin:$PATH" RAILS_ENV=production bash -c 'set -a; source ../discourse.env; set +a; exec "$@"' _ "$@"; }
discourse_run bin/rails c
UserEmail.create!(user: User.find_by_username("foo"), email: "foo@theirexternalmail.com")
```

### LDAP integration

* LDAP integration: on the login pop-up, you can choose "Login with LDAP" and use your YunoHost credentials

![Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/login.png)

Default administrator and YunoHost users must login using LDAP:
* click on the "with LDAP" button
* use your YunoHost credentials

When disabling Local Login and other authentication services, clicking the `Login` or `Sign Up` button will directly bring up the LDAP Login popup.

![Disable Local](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/disable_local.png)

![LDAP Login Popup](https://raw.githubusercontent.com/jonmbake/screenshots/master/discourse-ldap-auth/ldap_popup.png)

### Installing plugins

```bash
cd /var/www/discourse/discourse
discourse_run() { sudo -u discourse env PATH="/opt/rbenv/versions/discourse/bin:$PATH" RAILS_ENV=production bash -c 'set -a; source ../discourse.env; set +a; exec "$@"' _ "$@"; }
discourse_run bin/rake --trace plugin:install repo=https://github.com/discourse/discourse-solved
discourse_run bin/rake --trace db:migrate
discourse_run bin/rake --trace assets:precompile
systemctl restart discourse
```
