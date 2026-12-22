import configparser, dbus, json, os, pathlib, re, requests, sys, urllib.parse

ENDPOINTS = {
    "Z.AI":"https://api.z.ai/api/paas/v4/chat/completions",
    "OpenAI":"https://api.openai.com/v1/chat/completions",
    "Groq":"https://api.groq.com/openai/v1/chat/completions",
    "DeepSeek":"https://api.deepseek.com/chat/completions",
    "OpenRouter":"https://openrouter.ai/api/v1/chat/completions"
}
SYSTEM = """Answer concisely in the user's language. Use standard Markdown, including emphasis and lists where helpful. Avoid HTML and embedded images. Put code and shell commands in fenced blocks with a language tag. Expand when asked."""

def credential(provider, uid):
    if provider not in (*ENDPOINTS, 'Gemini','Anthropic') or not re.fullmatch('[0-9a-f]{16,40}',uid):
        raise ValueError()
    app='Dusk Chat'
    wallet=dbus.Interface(dbus.SessionBus().get_object('org.kde.kwalletd6','/modules/kwalletd6'),'org.kde.KWallet')
    handle=wallet.open('kdewallet',0,app)
    if handle<0:return ''
    return str(wallet.readPassword(handle,app,provider+'-'+uid,app))

def ask(data):
    profile=data['profile']
    turns=data['turns']
    provider,model=profile['provider'],profile['model']
    if not re.fullmatch(r'[a-zA-Z0-9][a-zA-Z0-9_./:+@-]{0,159}',model) or '..' in model:
        return dict(error='Check the model ID in Profiles.')
    key=credential(provider,profile['id'])
    if not key:return dict(error='Unlock KDE Wallet or replace the key in Profiles.')
    if provider=='Gemini':
        url='https://generativelanguage.googleapis.com/v1beta/models/'+urllib.parse.quote(model,safe='-_.')+':generateContent'
        headers={'x-goog-api-key':key}
        payload={'contents':turns,'systemInstruction':{'parts':[{'text':SYSTEM}]}}
    else:
        messages=[{'role':'assistant' if t['role']=='model' else 'user','content':t['parts'][0]['text']} for t in turns]
        if provider=='Anthropic':
            url='https://api.anthropic.com/v1/messages'
            headers={'x-api-key':key,'anthropic-version':'2023-06-01'}
            payload={'model':model,'system':SYSTEM,'messages':messages,'max_tokens':4096}
        else:
            url=ENDPOINTS[provider]
            headers={'Authorization':'Bearer '+key}
            payload={'model':model,'messages':[{'role':'system','content':SYSTEM}]+messages}
    r=requests.post(url,headers=headers,json=payload,timeout=(6,65),allow_redirects=False)
    if r.status_code!=200:
        if provider=="Z.AI" and r.status_code==429:
            try: code=str(r.json()["error"]["code"])
            except (KeyError,ValueError,TypeError): code=""
            if code=="1113": return dict(error="Z.AI reports insufficient balance or no active resource package. Switch profiles or check your Z.AI plan.")
        return dict(error={400:'Check the model ID and request.',401:'Invalid API key. Edit the profile.',402:'Check your account balance.',403:'Access denied. Check the API key and model.',404:'Model unavailable. Check the model ID.',429:'Rate limit reached. Retry later or switch profiles.'}.get(r.status_code,'Service unavailable. Retry later.')+f' ({r.status_code})')
    result=r.json()
    if provider=='Gemini':
        parts=(result.get('candidates') or [{}])[0].get('content',{}).get('parts',[])
        reply=''.join(s.get('text','') for s in parts if not s.get('thought'))
    elif provider=='Anthropic':
        reply='\n'.join(s['text'] for s in result['content'] if s['type']=='text')
    else:
        reply=result['choices'][0]['message']['content']
    return dict(reply=reply.strip()) if reply and reply.strip() else dict(error='No answer returned. Try rephrasing.')

if __name__=='__main__':
    try:
        path=pathlib.Path(os.environ['XDG_RUNTIME_DIR'])/('duskchat-'+str(int(sys.argv[1]))+'.ini')
        config=configparser.ConfigParser(interpolation=None)
        try:config.read(path)
        finally:path.unlink(missing_ok=True)
        result=ask(json.loads(urllib.parse.unquote(config['General']['payload'].strip('"'))))
    except requests.RequestException:result=dict(error='Connection failed. Check your network and retry.')
    except Exception:result=dict(error='Could not read the reply or KDE Wallet. Please retry.')
    print(json.dumps(result))
