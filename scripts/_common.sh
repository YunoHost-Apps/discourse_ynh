#!/bin/bash

#=================================================
# COMMON VARIABLES AND CUSTOM HELPERS
#=================================================

libjemalloc="$(ldconfig -p | grep libjemalloc | awk 'END {print $NF}')"

discourse_ruby_version="4.0"

# Builds the Ruby version Discourse needs with the helpers, since the ruby resource of YunoHost 12 cannot change versions
discourse_ruby_install() {
    ruby_version="$discourse_ruby_version"
    _discourse_ruby_helper install
}

# Calls the ynh_ruby_<action> helper through a name built at runtime
_discourse_ruby_helper() {
    local helper="ynh_ruby_$1"
    "$helper"
}

# Puts the Ruby already built for the app in the PATH
discourse_ruby_load() {
    ruby_version=$(ynh_app_setting_get --key=ruby_version)
    _ynh_load_ruby_in_path_and_other_tweaks
}

discourse_env_file="$install_dir/discourse.env"

# Runs a command as the app user with Ruby, Node and the DISCOURSE_* settings loaded
_exec_as_app_with_ruby_node() {
    ynh_exec_as_app env PATH="$path_with_nodejs:$path_with_ruby:$PATH" \
        bash -c 'set -a; source "$0"; set +a; exec env "$@"' "$discourse_env_file" "$@"
}

discourse_load_smtp_credentials() {
    if [ "${custom_smtp:-0}" -eq 1 ]; then
        smtp_user="$custom_smtp_user"
        smtp_pwd="$custom_smtp_pwd"
    else
        # Default: send emails with the mail account of the app's system user
        smtp_user="$app"
        smtp_pwd="$(ynh_app_setting_get --key=mail_pwd)"
    fi
}

# Returns true if a swap partition is enabled, false otherwise
# usage: is_swap_present
is_swap_present() {
    [ $(awk '/^SwapTotal:/{print $2}' /proc/meminfo)  -gt 0 ]
}

# Returns true if swappiness higher than 10
# usage: is_swappiness_sufficient
is_swappiness_sufficient() {
    [ $(cat /proc/sys/vm/swappiness)  -gt 10 ]
}

# Returns true if specified free memory is available (RAM + swap)
# usage: is_memory_available MEMORY (in bytes)
is_memory_available() {
    local needed_memory=$1
    local freemem="$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)"
    local freeswap="$(awk '/^SwapFree:/{print $2}' /proc/meminfo)"
    [ $(($freemem+$freeswap)) -gt $needed_memory ]
}

# Warns when swap, swappiness or available memory are below what Discourse needs
check_memory_requirements() {
    if ! is_swap_present ; then
        ynh_print_warn "You must have a swap partition in order to install and use this application"
    elif ! is_swappiness_sufficient ; then
        ynh_print_warn "Your swappiness must be higher than 10; please see https://en.wikipedia.org/wiki/Swappiness"
    elif ! is_memory_available 1000000 ; then
        ynh_print_warn "You must have a minimum of 1Gb available memory (RAM+swap) for the installation"
    fi
}

tools_prefix="$install_dir/dependencies"

# Returns true if the argument is a secret_key_base Discourse accepts: 128 lowercase hex characters
is_valid_secret_key_base() {
    [[ "$1" =~ ^[0-9a-f]{128}$ ]]
}

# Installs the libvips >= 8.18 Discourse requires, since Debian only ships older versions
install_libvips() {
    ynh_setup_source --source_id="libvips" --dest_dir="$tools_prefix/vips" --full_replace
    ln -s "$(basename "$tools_prefix"/vips/lib/libvips-cpp.so.*)" "$tools_prefix/vips/lib/libvips.so.42"
}

install_oxipng() {
    ynh_setup_source --source_id="oxipng" --dest_dir="$install_dir/oxipng_source"
    mkdir -p "$tools_prefix/bin"
    mv "$install_dir/oxipng_source/oxipng" "$tools_prefix/bin/oxipng"
    ynh_safe_rm "$install_dir/oxipng_source"
}

# Puts Discourse's pre-built frontend in place so assets:precompile can skip the JS build
install_prebuilt_assets() {
    local assets_dir="$install_dir/prebuilt_assets"
    ynh_setup_source --source_id="prebuilt_assets" --dest_dir="$assets_dir" --full_replace
    ynh_safe_rm "$install_dir/discourse/frontend/discourse/dist"
    ynh_safe_rm "$install_dir/discourse/app/assets/generated"
    mv "$assets_dir/core" "$install_dir/discourse/frontend/discourse/dist"
    mv "$assets_dir/plugins" "$install_dir/discourse/app/assets/generated"
    ynh_safe_rm "$assets_dir"
}

ynh_maintenance_mode_ON () {
    # Create an html to serve as maintenance notice
    echo "<!DOCTYPE html>
<html>
<head>
<meta http-equiv="refresh" content="3">
<title>Your app $app is currently under maintenance!</title>
<style>
    body {
        width: 70em;
        margin: 0 auto;
    }
</style>
</head>
<body>
<h1>Your app $app is currently under maintenance!</h1>
<p>This app has been put under maintenance by your administrator at $(date)</p>
<p>Please wait until the maintenance operation is done. This page will be reloaded as soon as your app will be back.</p>

</body>
</html>" > "/var/www/html/maintenance.$app.html"

    # Create a new nginx config file to redirect all access to the app to the maintenance notice instead.
    echo "# All request to the app will be redirected to ${path}_maintenance and fall on the maintenance notice
rewrite ^${path}/(.*)$ ${path}_maintenance/? redirect;
# Use another location, to not be in conflict with the original config file
location ${path}_maintenance/ {
alias /var/www/html/ ;

try_files maintenance.$app.html =503;
}" > "/etc/nginx/conf.d/$domain.d/maintenance.$app.conf"

    # The current config file will redirect all requests to the root of the app.
    # To keep the full path, we can use the following rewrite rule:
    #     rewrite ^${path}/(.*)$ ${path}_maintenance/\$1? redirect;
    # The difference will be in the $1 at the end, which keep the following queries.
    # But, if it works perfectly for a html request, there's an issue with any php files.
    # This files are treated as simple files, and will be downloaded by the browser.
    # Would be really be nice to be able to fix that issue. So that, when the page is reloaded after the maintenance, the user will be redirected to the real page he was.

    systemctl reload nginx
}

ynh_maintenance_mode_OFF () {
    # Rewrite the nginx config file to redirect from ${path}_maintenance to the real url of the app.
    echo "rewrite ^${path}_maintenance/(.*)$ ${path}/\$1 redirect;" > "/etc/nginx/conf.d/$domain.d/maintenance.$app.conf"
    systemctl reload nginx

    # Sleep 4 seconds to let the browser reload the pages and redirect the user to the app.
    sleep 4

    # Then remove the temporary files used for the maintenance.
    rm "/var/www/html/maintenance.$app.html"
    rm "/etc/nginx/conf.d/$domain.d/maintenance.$app.conf"

    systemctl reload nginx
}
