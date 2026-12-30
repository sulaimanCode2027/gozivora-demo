<#--
  GoZivora email layout. Every Keycloak HTML email (verify, reset, admin actions,
  login alerts...) is wrapped in this. Email clients ignore <style> blocks and
  web fonts, so everything is inline styles + tables, and the logo is styled text
  (images and SVG are often blocked by mail clients).
-->
<#macro emailLayout>
<#assign isLtr = ltr>
<#assign align = isLtr?then('left','right')>
<!DOCTYPE html>
<html lang="${locale.language}" dir="${isLtr?then('ltr','rtl')}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="color-scheme" content="light">
  <title>GoZivora</title>
</head>
<body style="margin:0;padding:0;background:#f4f1ea;">
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:#f4f1ea;">
    <tr>
      <td align="center" style="padding:32px 12px;">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px;">
          <!-- Header -->
          <tr>
            <td align="center" style="background:#0f3d2e;border-radius:20px 20px 0 0;padding:26px 24px;">
              <span dir="ltr" style="font-family:Arial,Helvetica,sans-serif;font-size:28px;font-weight:800;letter-spacing:-0.5px;line-height:1;">
                <span style="color:#ff8a00;">Go</span><span style="color:#ffffff;">zivora</span>
              </span>
            </td>
          </tr>
          <!-- Body -->
          <tr>
            <td dir="${isLtr?then('ltr','rtl')}" align="${align}" style="background:#ffffff;padding:34px 32px 30px;font-family:Arial,Helvetica,Tahoma,sans-serif;font-size:15px;line-height:1.6;color:#202939;text-align:${align};">
              <#nested>
            </td>
          </tr>
          <!-- Footer -->
          <tr>
            <td align="center" style="background:#fff5e6;border-radius:0 0 20px 20px;padding:18px 24px;font-family:Arial,Helvetica,Tahoma,sans-serif;font-size:12px;line-height:1.5;color:#697586;">
              ${msg("gzEmailFooter")}<br>&copy; GoZivora
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>
</#macro>

<#-- Reusable call-to-action block: title, intro, big button, expiry, fallback link -->
<#macro actionEmail title intro button link expiry>
<h1 style="margin:0 0 12px;font-size:22px;line-height:1.3;color:#0f3d2e;font-weight:800;">${title}</h1>
<p style="margin:0 0 24px;">${intro}</p>
<table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 24px;">
  <tr>
    <td align="center" bgcolor="#ff8a00" style="border-radius:14px;">
      <a href="${link}" target="_blank" style="display:inline-block;padding:14px 30px;font-family:Arial,Helvetica,Tahoma,sans-serif;font-size:16px;font-weight:700;color:#ffffff;text-decoration:none;border-radius:14px;">${button}</a>
    </td>
  </tr>
</table>
<p style="margin:0 0 6px;color:#697586;font-size:13px;">${expiry}</p>
<p style="margin:0 0 22px;color:#697586;font-size:13px;">${msg("gzEmailIgnore")}</p>
<p style="margin:0;padding-top:16px;border-top:1px solid #eef0f2;color:#697586;font-size:12px;">
  ${msg("gzEmailFallback")}<br>
  <a href="${link}" dir="ltr" style="color:#00893c;word-break:break-all;">${link}</a>
</p>
</#macro>
