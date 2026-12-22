const {execFileSync}=require('node:child_process');
const path=require('node:path');
for(const script of ['verify-interactions.cjs','verify-live-colors.cjs'])execFileSync(process.execPath,[path.join(__dirname,script)],{stdio:'inherit'});
