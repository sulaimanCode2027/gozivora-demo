<#import "template.ftl" as layout>
<@layout.emailLayout>
  <@layout.actionEmail
    title=msg("gzEmailResetTitle")
    intro=msg("gzEmailResetIntro")
    button=msg("gzEmailResetButton")
    link=link
    expiry=msg("gzEmailExpiry", linkExpirationFormatter(linkExpiration))/>
</@layout.emailLayout>
