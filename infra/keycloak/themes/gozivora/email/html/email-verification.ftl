<#import "template.ftl" as layout>
<@layout.emailLayout>
  <@layout.actionEmail
    title=msg("gzEmailVerifyTitle")
    intro=msg("gzEmailVerifyIntro")
    button=msg("gzEmailVerifyButton")
    link=link
    expiry=msg("gzEmailExpiry", linkExpirationFormatter(linkExpiration))/>
</@layout.emailLayout>
