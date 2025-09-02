Have a look at C:\work\opengrok\local-docs\opengrok-setup-README.md

I need the TL;DR to set this up on Windows. 
I already have ctags on the path.
The opengrok release bundle is extracted to c:\work\opengrok\dist
I've made sure opengrok-tool bins are correctly on my PATH: opengrok, opengrok-config-merge, opengrok-deploy, opengrok-groups, opengrok-indexer, opengrok-java, opengrok-mirror, opengrok-projadm, opengrok-reindex-project, opengrok-sync
My JAVA_HOME configured correctly.
Tomcat is available here: C:\work\opengrok\tomcat
I'd like to store all data, logs, etc. in reasonable places under c:\work\opengrok\data
I want my servers to listen on 127.0.0.1 (not 0.0.0.0).

Can you write me a setup ps1 script to get everything layed out and configured in typical way?

If you have to create admins and or users + passwords for anything, that's fine. Just pick something simple and obvious and document it in c:\work\opengrok\users.txt

Also, if you think some convenience ps1 scripts for starting / stopping relevant processes would be handy, you can place them in c:\work\opengrok\ [probably just helper scripts for starting and stopping tomcat, I guess] ?

And maybe a script to run after everything is "probably" setup correctly to run some verification checks (maybe CURL the server).

Create a plan and write it to PLAN.md. As you work, you will keep PLAN.md up to date.

 ANY QUESTIONS?
 