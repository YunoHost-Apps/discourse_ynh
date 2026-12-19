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

Use the admin panel of your Discourse to configure this app.

### Sending emails

By default, Discourse sends emails through the YunoHost mail server as `__APP__@__DOMAIN__`. No setup is needed. Keep that address in the Discourse `notification_email` setting, because the mail server refuses any other sender for this account.

### Configuring "Reply-By-Email"

Discourse sends and receives emails with the same account, so reply-by-email needs a dedicated YunoHost user (for example `forum`).

1. Create the user on your Discourse domain: `yunohost user create forum`. Give it no app permissions, since its password also opens the YunoHost portal.
2. Add two mail aliases to that user: `notification@your.domain.tld` and `reply@your.domain.tld`. The mail server delivers `reply+anything@` to `reply@`.
3. In the YunoHost webadmin, open Applications → Discourse → Config panel. Enable *Send emails as a dedicated YunoHost user*, choose the user and enter its password. The password must not contain a single quote (`'`).
4. In the Discourse admin, set `notification_email` to `notification@your.domain.tld` and `reply_by_email_address` to `reply+%{reply_key}@your.domain.tld`.
5. Enable POP3 in Dovecot (see [this thread](https://forum.yunohost.org/t/how-to-enable-pop3-in-yunohost/1662/2)), check it with `systemctl restart dovecot && dovecot -n`, and open port `995`.
6. In the Discourse admin, set up POP3 polling with your main YunoHost domain as host, port `995` with SSL, and the dedicated user's credentials. See [step 5 of this guide](https://meta.discourse.org/t/set-up-reply-via-email-support/14003).

If you later change the user's password in YunoHost, change it in the config panel and in the Discourse POP3 settings too. Otherwise Discourse stops sending and receiving emails.

To test, use "Send Test Email" in `/admin/email` and look at the "Sent" and "Skipped" tabs. Logs are in `__INSTALL_DIR__/discourse/log/production.log` and `/var/log/mail.log`. A webmail app such as [Roundcube](https://github.com/YunoHost-Apps/roundcube_ynh) lets you check that the dedicated user receives mail.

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
