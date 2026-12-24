# Translated from the old Thunderbird profile's msgFilterRules.dat
# (22 filters; multi-action filters split into consecutive blocks).
# TB filter semantics: "all addresses" covers To/Cc/Bcc + sender, so
# header :all matches that; TB "begins with" becomes a regex anchor.
# Filter order is preserved from the original file.

require ["fileinto", "mailbox", "imap4flags", "envelope", "regex"];

# BGT
if anyof(    address :is ["From","To","Cc","Bcc"] "talk-ml@binaergewitter.de") {
    fileinto "Infos/BGT";
    stop;
}

# Reisen Preise
if anyof(    address :is ["From","To","Cc","Bcc"] "airhint.com@syntax-fehler.de") {
    fileinto "Reisen/prices";
    stop;
}

# google-groups (disabled in TB; kept for parity)
if anyof(    header :contains "x-google-group-id" "1",
        header :contains "x-google-group-id" "2",
        header :contains "x-google-group-id" "3",
        header :contains "x-google-group-id" "4",
        header :contains "x-google-group-id" "5",
        header :contains "x-google-group-id" "6",
        header :contains "x-google-group-id" "7",
        header :contains "x-google-group-id" "8",
        header :contains "x-google-group-id" "9",
        header :contains "x-google-group-id" "0") {
    fileinto "Junk/groups";
    stop;
}

# Subject contains: Deal-Alarm
if allof(
    header :contains "Subject" "Deal-Alarm",
    header :contains "From" "nicht-antworten@mydealz.de") {
    fileinto "Einkaufen/Werbung";
    stop;
}

# Misa
if anyof(    address :is ["From","To","Cc","Bcc"] "melissa.tiono@googlemail.com") {
    fileinto "Misa";
    stop;
}

# Paketankündigungen und Zustellungen
if anyof(    header :contains "From" "noreply@paketankuendigung.myhermes.de",
        header :contains "Subject" ": delivery confirmed",
        header :contains "Subject" "has been signed for",
        header :contains "Subject" "Your package is ready to pick up",
        header :contains "Subject" "BESTELLUNG ZUGESTELLT",
        header :contains "Subject" "Ihre DHL Sendung kommt bald",
        header :contains "Subject" "has shipped",
        header :contains "Subject" ": at local delivery company",
        header :contains "Subject" "Ihr DHL Paket kommt heute",
        header :contains "Subject" "Ihr DHL Paket wird gleich zugestellt",
        header :contains "Subject" ": delivery update",
        header :contains "Subject" ": out for delivery",
        header :contains "Subject" ": cleared customs",
        header :contains "Subject" "Ihr DHL Paket kommt bald",
        header :contains "Subject" "Erinnerung: Holen Sie Ihr Paket bei Amazon Hub Locker",
        header :matches "Subject" "Abgeholt: *",
        header :contains "From" "NoReply.ODD@dhl.com") {
    fileinto "Einkaufen/Zustellung";
    stop;
}

# To is: e-wie-einfach@syntax-fehler.de
if anyof(    address :is ["From","To","Cc","Bcc"] "e-wie-einfach@syntax-fehler.de") {
    fileinto "Wohnen";
    stop;
}

# Mailing List Memberships
if anyof(    header :contains "Subject" "mailing list memberships reminder") {
    fileinto "Infos";
    stop;
}

# games
if anyof(    address :contains ["From","To","Cc","Bcc"] "steam@syntax-fehler.de") {
    fileinto "Infos/Games";
    stop;
}

# Finanzen
if anyof(    address :is ["From","To","Cc","Bcc"] "bmwbank@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "bmwbank.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "scalable.capital@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "liberapay.com@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "stripe.com@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "quirion.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "diebayerische.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "kabelbw.de@syntax-fehler.de") {
    fileinto "wichtig/Finanzen";
    stop;
}

# EInkaufen Werbung
if anyof(    header :contains "To" "stickermule-misa@syntax-fehler.de",
        header :contains "Subject" ": how did it go?",
        header :contains "From" "official@anycubic.com") {
    fileinto "Einkaufen/Werbung";
    stop;
}

# Einkaufen Messages
if anyof(    header :contains "To" "ebay-kleinanzeigen.de@syntax-fehler.de",
        header :contains "Subject" ":how did it go?") {
    fileinto "Einkaufen/Messages";
    stop;
}

# Shack
if anyof(    address :contains ["From","To","Cc","Bcc"] "mitglieder@lists.shackspace.de",
        address :contains ["From","To","Cc","Bcc"] "mitglieder@shackspace.de",
        address :contains ["From","To","Cc","Bcc"] "key@lists.shackspace.de",
        address :contains ["From","To","Cc","Bcc"] "key@shackspace.de",
        address :contains ["From","To","Cc","Bcc"] "public@lists.shackspace.de",
        address :contains ["From","To","Cc","Bcc"] "public@shackspace.de") {
    fileinto "Shack";
    stop;
}

# Reisen
if allof(
    address :is ["From","To","Cc","Bcc"] "vvs.de@syntax-fehler.de",
    address :is ["From","To","Cc","Bcc"] "bahn.de@syntax-fehler.de") {
    fileinto "Reisen";
    stop;
}

# To is: dmarc-rua@syntax-fehler.de
if anyof(    address :is ["From","To","Cc","Bcc"] "dmarc-rua@syntax-fehler.de") {
    fileinto "Infos/DMARC";
    stop;
}

# To is: talk-ml@lists.binaergewitter.de
if anyof(    address :is ["From","To","Cc","Bcc"] "talk-ml@lists.binaergewitter.de") {
    fileinto "Infos/BGT";
    stop;
}

# To is: tz-announce@syntax-fehler.de
if anyof(    address :is ["From","To","Cc","Bcc"] "tz-announce@syntax-fehler.de") {
    fileinto "Infos/tz-announce";
    stop;
}

# Social Work
if anyof(    address :is ["From","To","Cc","Bcc"] "linkedin@syntax-fehler.de") {
    fileinto "Infos/Social";
    stop;
}

# Einkaufen
if anyof(    address :is ["From","To","Cc","Bcc"] "banggood.com@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "aliexpress.com@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "thalia.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "ebay.de@syntax-fehler.de",
        address :contains ["From","To","Cc","Bcc"] "bambulab.com@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "amazon@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "epicgames.com@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "paypal.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "dhl.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "saturn.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "lidl.de@syntax-fehler.de",
        address :is ["From","To","Cc","Bcc"] "mi.com@syntax-fehler.de") {
    fileinto "Einkaufen";
    stop;
}

# Github
if anyof(    header :contains "x-original-to" "github-notify@syntax-fehler.de") {
    fileinto "Infos/Github";
    stop;
}

# Always Spam (disabled in TB; kept for parity — do NOT enable without review,
# # it would discard mail addressed to these aliases)
# if anyof(    address :is ["From","To","Cc","Bcc"] "adobe.com@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "silkroad@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "bit.ly@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "rockstar@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "quin@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "felixrichter@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "remida.at@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "ps3hax.net@syntax-fehler.de",
#         header :contains "x-original-to" "zomgpop.lolwut.com@syntax-fehler.de",
#         header :contains "x-original-to" "godlike1@syntax-fehler.de",
#         header :contains "x-original-to" "godlike11@syntax-fehler.de",
#         header :contains "x-original-to" "godlike@syntax-fehler.de",
#         header :contains "x-original-to" "upspin@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "tes@syntax-fehler.de",
#         address :contains ["From","To","Cc","Bcc"] "aidsballs.niggertits@syntax-fehler.de",
#         address :contains ["From","To","Cc","Bcc"] "rappelz@syntax-fehler.de",
#         address :contains ["From","To","Cc","Bcc"] "gpotato@syntax-fehler.de",
#         address :contains ["From","To","Cc","Bcc"] "neopets@syntax-fehler.de") {
#     fileinto "Junk";
#     stop;
# }

# More Spam (disabled in TB; kept for parity)
# if anyof(    address :is ["From","To","Cc","Bcc"] "neopets@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "bit.ly@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "silkroad@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "githubohnoyoudont@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "superbob@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "tes@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "tumblr.com@syntax-fehler.de",
#         address :is ["From","To","Cc","Bcc"] "ps3hax.net@syntax-fehler.de") {
#     fileinto "Junk";
#     stop;
# }