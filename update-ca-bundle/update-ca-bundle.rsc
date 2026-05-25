:if ([:len [/system script find where name="update-ca-bundle"]] > 0) do={
    /system script remove [/system script find where name="update-ca-bundle"];
}

/system script add name="update-ca-bundle" policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon source={
    :local caUrl "https://curl.se/ca/cacert.pem";
    :local newFile "cacert.pem";
    :local oldFile "old_cacert.pem";
    :local minSize 5000;

    :local installCertificates do={
        :local importFile $fileName;
        :local trustedBefore [:len [/certificate find where trusted]];
        :local totalBefore [:len [/certificate find]];

        :put ("Installing certificates from " . $importFile);
        /log info ("Installing certificates from " . $importFile);

        :local importOk true;

        :do {
            /certificate import file-name=$importFile passphrase="" trusted=yes;
        } on-error={
            :set importOk false;
        };

        :if ($importOk = true) do={
            :delay 5s;
            :local trustedAfter [:len [/certificate find where trusted]];
            :local totalAfter [:len [/certificate find]];

            :put "Certificate install finished";
            :put ("Total certificates before: " . $totalBefore);
            :put ("Total certificates after: " . $totalAfter);
            :put ("Trusted certificates before: " . $trustedBefore);
            :put ("Trusted certificates after: " . $trustedAfter);

            /log info ("CA bundle install finished. Trusted certificates: " . $trustedAfter);
            :return true;
        } else={
            :put "Certificate install failed";
            /log error "Certificate install failed";
            :return false;
        };
    };

    :put "Starting CA bundle update";
    /log info "Starting CA bundle update";

    :if ([:len [/file find where name=$newFile]] > 0) do={
        :if ([:len [/file find where name=$oldFile]] > 0) do={
            :put "Removing existing old_cacert.pem";
            /file remove [/file find where name=$oldFile];
        };

        :put "Renaming cacert.pem to old_cacert.pem";
        /file set [/file find where name=$newFile] name=$oldFile;
    } else={
        :put "No existing cacert.pem found";
    };

    :put ("Downloading " . $caUrl);
    :local fetchOk true;

    :do {
        /tool fetch url=$caUrl dst-path=$newFile check-certificate=no;
    } on-error={
        :set fetchOk false;
        :put "Download command failed";
        /log error "CA bundle download command failed";
    };

    :delay 12s;

    :local downloaded [/file find where name=$newFile];

    :if (($fetchOk = true) && ([:len $downloaded] > 0) && ([/file get $downloaded size] > $minSize)) do={
        :put ("Download completed. File size: " . [/file get $downloaded size] . " bytes");

        :local installOk [$installCertificates fileName=$newFile];

        :if ($installOk = true) do={
            :put "CA bundle update completed successfully";
            /log info "CA bundle update completed successfully";
        } else={
            :put "Restoring previous cacert.pem because install failed";

            :if ([:len [/file find where name=$newFile]] > 0) do={
                /file remove [/file find where name=$newFile];
            };

            :if ([:len [/file find where name=$oldFile]] > 0) do={
                /file set [/file find where name=$oldFile] name=$newFile;
            };
        };
    } else={
        :put "Download did not complete correctly";
        /log error "CA bundle download did not complete correctly";

        :if ([:len [/file find where name=$newFile]] > 0) do={
            :put "Removing incomplete cacert.pem";
            /file remove [/file find where name=$newFile];
        };

        :if ([:len [/file find where name=$oldFile]] > 0) do={
            :put "Restoring old_cacert.pem back to cacert.pem";
            /file set [/file find where name=$oldFile] name=$newFile;
        } else={
            :put "No old_cacert.pem available to restore";
        };
    };
}

:local scheduleName "update-ca-bundle-auto";
:if ([:len [/system scheduler find where name=$scheduleName]] = 0) do={
    /system scheduler add name=$scheduleName start-time=03:15:00 interval=4w on-event="/system script run update-ca-bundle" policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon;
} else={
    /system scheduler set [/system scheduler find where name=$scheduleName] start-time=03:15:00 interval=4w on-event="/system script run update-ca-bundle" disabled=no policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon;
}
