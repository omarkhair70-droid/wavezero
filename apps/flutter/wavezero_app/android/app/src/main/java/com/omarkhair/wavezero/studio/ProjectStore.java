package com.omarkhair.wavezero.studio;

import java.io.*;
import java.nio.file.*;
import java.security.*;
import java.util.*;

/** Single-writer project store, shared by the Android worker and desktop tests.
 * Only a committed index makes a source or take visible. No untrusted paths. */
public final class ProjectStore {
    private final File root, sources, index, outputs;
    private final Session.PngDecoder decoder;
    private Session staged;
    private File picked;
    private String rawHash;

    public ProjectStore(File root, Session.PngDecoder decoder) throws IOException {
        this.root = root;
        this.decoder = decoder;
        sources = new File(root,"sources");
        index = new File(root,"projects");
        outputs = new File(root,"output");
        for (File folder : new File[]{root,sources,index,outputs})
            if (!folder.isDirectory() && !folder.mkdirs()) throw new IOException("Storage unavailable");
    }

    private static String hash(File f) throws IOException {
        try (InputStream stream = new FileInputStream(f)) {
            MessageDigest d = MessageDigest.getInstance("SHA-256");
            byte[] b = new byte[32768];
            for (int n; (n = stream.read(b)) != -1;) d.update(b,0,n);
            StringBuilder s = new StringBuilder();
            for(byte v:d.digest()) s.append(String.format(Locale.ROOT,"%02x",v&255));
            return s.toString();
        } catch (NoSuchAlgorithmException e) { throw new IOException(e); }
    }
    static Map<String,Object> map(Object... pairs) {
        Map<String,Object> m = new LinkedHashMap<>();
        for(int i=0;i<pairs.length;i+=2) m.put((String)pairs[i],pairs[i+1]);
        return m;
    }
    private static String key(String s) throws IOException {
        if(s==null || !s.matches("[0-9a-f-]{36}|[0-9a-f]{64}")) throw new IOException("Invalid key");
        return s;
    }
    private File idx(String id) throws IOException { return new File(index,key(id)+".wzp"); }
    private File media(String id) throws IOException { return new File(sources,key(id)+"/source.wav"); }
    private File take(String id,String t) throws IOException {return new File(root,key(id)+"-"+key(t)+".wav");}
    private File outputPath(Properties p,String k) throws IOException {
        return new File(outputs,key(p.getProperty(k))+(k.equals("mix")?".wav":".zip"));
    }
    private File asset(Properties p,String k) throws IOException {
        File f=outputPath(p,k);
        if (!hash(f).equals(p.getProperty(k+"Hash"))) throw new IOException("Output damaged");
        return f;
    }
    private Properties read(String id) throws IOException {
        Properties p = new Properties();
        try(InputStream in = new FileInputStream(idx(id))) {p.load(in);}
        if(!"1".equals(p.getProperty("version")) || !id.equals(p.getProperty("id")))
            throw new IOException("Unsupported project");
        return p;
    }
    private void save(Properties p) throws IOException {
        File to=idx(p.getProperty("id")), tmp=File.createTempFile("draft-",".part",index);
        try {
            try(FileOutputStream out=new FileOutputStream(tmp)) {p.store(out,null);out.getFD().sync();}
            Files.move(tmp.toPath(),to.toPath(),StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
        } finally {tmp.delete();}
    }
    private static int duration(File f) throws IOException {
        int ms=Mix.duration(f);
        if(ms<1 || ms>60000) throw new IOException("Choose up to 60 seconds of PCM16 audio");
        return ms;
    }
    public void discard(){staged=null;picked=null;rawHash=null;}
    public Map<String,Object> inspect(File input) throws IOException {
        discard();
        try(DataInputStream in=new DataInputStream(new FileInputStream(input))){
            if(in.readInt()==0x52494646) {
                int ms=duration(input);
                rawHash=hash(input);
                picked=input;
                return map("title","WAV · "+rawHash.substring(0,8),"kind","LOCAL_WAV","id",rawHash,
                    "hash",rawHash,"duration",ms,"cover",null,"duplicate",idx(rawHash).exists());
            }
        }
        Session s=Session.inspect(input,decoder);
        boolean duplicate=idx(s.id).exists();
        if(duplicate) {
            verifyIdentity(s,read(s.id));
        }
        staged=s;
        return map("title",s.title,"id",s.id,"hash",s.sourceHash,"kind",s.kind,"cover",s.cover,
            "duration",Math.round(1000f*s.frames/s.rate),"duplicate",duplicate);
    }
    private static void verifyIdentity(Session s, Properties prior) throws IOException {
        if(!s.sourceHash.equals(prior.getProperty("hash")) || !s.coverHash.equals(prior.getProperty("art"))
                || !s.title.equals(prior.getProperty("title")) || !s.kind.equals(prior.getProperty("kind"))
                || !s.createdAt.equals(prior.getProperty("createdAt",s.createdAt)))
            throw new IOException("Session ID conflict. Original preserved.");
    }
    public Map<String,Object> commit() throws IOException {
        if(staged==null && picked==null) throw new IOException("Choose a source");
        Session s=staged;
        String id=s==null?rawHash:s.id;
        File source=media(id);
        if(s!=null) {
            // A user can reselect the original matching bytes if one component
            // disappeared. Never replace an existing file, even on a digest conflict.
            if(idx(id).exists())verifyIdentity(s,read(id));
            if(idx(id).exists() && Files.isDirectory(source.getParentFile().toPath(),LinkOption.NOFOLLOW_LINKS)){
                File cover=new File(source.getParentFile(),"cover.png");
                if(!source.exists() || !cover.exists()){
                    if(source.exists() && !hash(source).equals(s.sourceHash)
                            || cover.exists() && !hash(cover).equals(s.coverHash))
                        throw new IOException("Session ID conflict. Original preserved.");
                    restoreMissing(source,s.wav,s.sourceHash);
                    restoreMissing(cover,s.cover,s.coverHash);
                }
            }
            s.commit(sources);
        } else if(!source.exists()){
            Files.createDirectories(source.getParentFile().toPath());
            File temp=File.createTempFile("copy-",".part",sources);
            try {
                try(FileOutputStream out=new FileOutputStream(temp)){
                    Files.copy(picked.toPath(),out);
                    out.getFD().sync();
                }
                if(!id.equals(hash(temp)))throw new IOException("Selected file changed");
                Files.move(temp.toPath(),source.toPath(),StandardCopyOption.ATOMIC_MOVE);
            } finally {temp.delete();}
        }
        if(!idx(id).exists()){
            Properties p=new Properties();
            p.setProperty("version","1");p.setProperty("id",id);
            p.setProperty("hash",s==null?id:s.sourceHash);
            p.setProperty("kind",s==null?"LOCAL_WAV":s.kind);
            p.setProperty("title",s==null?"WAV · "+id.substring(0,8):s.title);
            p.setProperty("art",s==null?"":s.coverHash);
            if(s!=null)p.setProperty("createdAt",s.createdAt);
            p.setProperty("duration",Integer.toString(duration(source)));
            p.setProperty("selected","");
            if(!hash(source).equals(p.getProperty("hash")))throw new IOException("Source changed");
            save(p);
        }
        discard();
        return open(id);
    }
    private static void restoreMissing(File file,byte[] bytes,String digest) throws IOException {
        if(Files.exists(file.toPath(),LinkOption.NOFOLLOW_LINKS))return;
        File tmp=File.createTempFile("restore-",".part",file.getParentFile());
        try {
            try(FileOutputStream out=new FileOutputStream(tmp)){
                out.write(bytes);
                out.getFD().sync();
            }
            if(!digest.equals(hash(tmp))) throw new IOException("Recovery checksum mismatch");
            Files.move(tmp.toPath(),file.toPath(),StandardCopyOption.ATOMIC_MOVE);
        } finally {tmp.delete();}
    }
    private static int number(Properties p,String k){return Integer.parseInt(p.getProperty(k,"0"));}
    private static Mix.Edit lane(Properties p,String k) {
        return new Mix.Edit(number(p,k+"start"),number(p,k+"end"),number(p,k+"offset"),
            Double.parseDouble(p.getProperty(k+"gain","1.0")),Boolean.parseBoolean(p.getProperty(k+"mute")));
    }
    private static Map<String,Object> edit(Mix.Edit e){
        return map("start",e.trimStartMs,"end",e.trimEndMs,"offset",e.offsetMs,"gain",e.gain,"mute",e.mute);
    }
    private static void putLane(Properties p,String k,Map<?,?> m,int ms) throws IOException {
        if(m==null || !(m.get("mute") instanceof Boolean))throw new IOException("Incomplete lane edit");
        for(String field:new String[]{"start","end","offset","gain","mute"})
            p.setProperty(k+field,String.valueOf(m.get(field)));
        Mix.Edit e;
        try {e=lane(p,k);}
        catch(NumberFormatException invalid){throw new IOException("Invalid lane edit",invalid);}
        if(e.trimStartMs<0||e.trimEndMs<0||(long)e.trimStartMs+e.trimEndMs>=ms
                ||e.offsetMs>60000||e.offsetMs< -60000
                ||(long)ms-e.trimStartMs-e.trimEndMs+e.offsetMs<=0||!(e.gain>=0 && e.gain<=2))
            throw new IOException("Invalid lane edit");
    }
    private Map<String,Object> view(Properties p,boolean full) throws IOException {
        String id=p.getProperty("id");
        File f=media(id);
        Map<String,Object> m=map("id",id,"title",p.getProperty("title"),"kind",p.getProperty("kind"),
            "hash",p.getProperty("hash"),"source",f.getAbsolutePath(),"duration",number(p,"duration"),
            "selected",p.getProperty("selected"),"backing",edit(lane(p,"b.")),"vocal",edit(lane(p,"v.")),
            "missing",!f.isFile(),"cover",null,"mix","","review","","takes",new ArrayList<>());
        if(!full)return m;
        if(!hash(f).equals(m.get("hash"))) throw new IOException("Missing or damaged original");
        if(!p.getProperty("art").isEmpty()) {
            Session s=Session.reopen(f.getParentFile(),decoder);
            verifyIdentity(s,p);
            m.put("cover",s.cover);
            m.put("createdAt",s.createdAt);
        }
        List<Object> takes=new ArrayList<>();
        for(String t:p.getProperty("takes","").split(",")) if(!t.isEmpty()){
            File v=take(id,t);
            if(!hash(v).equals(p.getProperty(t+".hash")))throw new IOException("Damaged take");
            takes.add(map("id",t,"path",v.getAbsolutePath(),"title",p.getProperty(t),
               "duration",duration(v),"timingUs",p.getProperty(t+".timingUs")));
        }
        m.put("takes",takes);
        // Only disposable derivatives may be detached. Preserve any healthy review
        // package even when the mix must be regenerated, and vice versa.
        boolean recoverMix=false, recoverReview=false;
        for(String k:new String[]{"mix","review"}) if(p.containsKey(k)) {
            File out=outputPath(p,k);
            if(!out.exists() || !hash(out).equals(p.getProperty(k+"Hash"))) {
                if(k.equals("mix"))recoverMix=true; else recoverReview=true;
            } else m.put(k,out.getAbsolutePath());
        }
        if(recoverMix || recoverReview)change(p,recoverMix,recoverReview);
        m.put("outputsRecovered",recoverMix || recoverReview);
        m.put("reviewTitle",p.getProperty("reviewTitle"));
        m.put("reviewCredit",p.getProperty("reviewCredit"));
        return m;
    }
    public Map<String,Object> open(String id) throws IOException {return view(read(id),true);}
    public List<Map<String,Object>> list() throws IOException {
        List<Map<String,Object>> items=new ArrayList<>();
        File[] files=index.listFiles((dir,name)->name.endsWith(".wzp"));
        if(files==null)throw new IOException("Cannot read shelf");
        Arrays.sort(files,(a,b)->Long.compare(b.lastModified(),a.lastModified()));
        for(File f:files) {
            String id=f.getName().replace(".wzp","");
            try {items.add(view(read(id),false));}
            catch(Exception e){items.add(map("id",id,"title","Unavailable","missing",true,"duration",0,"kind","UNKNOWN"));}
        }
        return items;
    }
    /** Only project sources and renders are indexed. A take is resolved on explicit audition. */
    public List<Map<String,Object>> library(String audition) throws IOException {
        List<Map<String,Object>> result=new ArrayList<>();
        for(Map<String,Object> row:list()){
            if(Boolean.TRUE.equals(row.get("missing")))continue;
            String id=(String)row.get("id");
            try {
                Properties p=read(id);
                File art=new File(media(id).getParentFile(),"cover.png");
                String artwork=null;
                if(art.isFile() && matches(art,p.getProperty("art")))artwork=art.toURI().toASCIIString();
                addLibraryRow(result,row,media(id),p.getProperty("hash"),artwork,"");
                if(p.containsKey("mix"))
                    addLibraryRow(result,row,outputPath(p,"mix"),p.getProperty("mixHash"),artwork," · Mix");
                if(audition!=null)for(String t:p.getProperty("takes","").split(",")) {
                    if(!t.isEmpty()&&take(id,t).getAbsolutePath().equals(audition))
                        addLibraryRow(result,row,take(id,t),p.getProperty(t+".hash"),artwork," · Take");
                }
            } catch(IOException e) {
                // A damaged index remains visible on the Studio shelf for recovery.
            }
        }
        return result;
    }
    private static boolean matches(File f,String digest) {
        try {
            return Files.isRegularFile(f.toPath(),LinkOption.NOFOLLOW_LINKS) && hash(f).equals(digest);
        } catch(IOException missing){return false;}
    }
    private static void addLibraryRow(List<Map<String,Object>> result,Map<String,Object> row,
            File f,String digest,String artwork,String label) {
        if(!matches(f,digest))return;
        try {
            result.add(map("trackId","device-audio-studio-"+row.get("id")+"-"+f.getName(),
                "title",row.get("title")+label,"albumName","WaveZero Studio",
                "contentUri",f.toURI().toASCIIString(),"path",f.getAbsolutePath(),
                "artworkUri",artwork,"durationMs",Mix.duration(f),"sizeBytes",f.length(),
                "dateAdded",f.lastModified()/1000,"mimeType","audio/wav","codec","PCM16"));
        } catch(IOException damaged){
            // A broken file cannot block unrelated recordings.
        }
    }
    private void change(Properties p,boolean invalidateMix,boolean invalidateReview) throws IOException {
        update(p,invalidateMix,invalidateReview,null);
    }
    private void update(Properties p,boolean invalidateMix,boolean invalidateReview,File newTake) throws IOException {
        List<File> old=new ArrayList<>();
        boolean published=false;
        try {
            for(String k:new String[]{"mix","review"}) {
                if((k.equals("mix")?invalidateMix:invalidateReview)&&p.containsKey(k)){
                    old.add(outputPath(p,k));p.remove(k);p.remove(k+"Hash");
                }
            }
            if(invalidateReview){p.remove("reviewTitle");p.remove("reviewCredit");}
            save(p);
            published=true;
        } finally {
            if(!published && newTake!=null)Files.deleteIfExists(newTake.toPath());
        }
        for(File f:old)Files.deleteIfExists(f.toPath());
    }
    public Map<String,Object> addTake(String id,File wav,long timingUs) throws IOException {
        int ms=duration(wav);
        open(id);
        Properties p=read(id);
        String t=UUID.randomUUID().toString(), all=p.getProperty("takes","");
        if(all.split(",").length>=32)throw new IOException("Keep up to 32 takes");
        File file=take(id,t);
        p.setProperty(t,"Take "+(number(p,"sequence")+1));
        p.setProperty("sequence",String.valueOf(number(p,"sequence")+1));
        p.setProperty(t+".timingUs",String.valueOf(timingUs));
        p.setProperty("takes",all.isEmpty()?t:all+","+t);p.setProperty("selected",t);
        putLane(p,"v.",edit(new Mix.Edit(0,0,(int)Math.max(-ms+1,Math.min(60000,Math.round(timingUs/1000.0))),1,false)),ms);
        String digest=hash(wav);
        p.setProperty(t+".hash",digest);
        File tmp=File.createTempFile("take-",".part",root);
        try {
            try(FileOutputStream out=new FileOutputStream(tmp)){
                Files.copy(wav.toPath(),out);
                out.getFD().sync();
            }
            if(!digest.equals(hash(tmp)) || duration(tmp)!=ms)throw new IOException("Selected take changed");
            Files.move(tmp.toPath(),file.toPath(),StandardCopyOption.ATOMIC_MOVE);
        } finally {tmp.delete();}
        update(p,true,true,file);
        return open(id);
    }
    public File output(String id,boolean review) throws IOException {return asset(read(id),review?"review":"mix");}
    public void monitor(String id, File target) throws IOException {
        open(id);
        Mix.Edit backing=lane(read(id),"b.");
        if(backing.mute || backing.gain==0)return;
        Mix.render(media(id),null,backing,null,target);
    }
    public Map<String,Object> command(String method,String id,Map<?,?> args) throws IOException {
        open(id);
        Properties p=read(id);
        String selected=p.getProperty("selected"),t=(String)args.get("takeId");
        switch(method) {
            case "edit":
                String sel=(String)args.get("selected");
                if(sel==null || (!sel.isEmpty()&&!p.containsKey(key(sel))))throw new IOException("Select a take");
                Properties prev=(Properties)p.clone();
                p.setProperty("selected",sel);
                putLane(p,"b.",(Map<?,?>)args.get("backing"),duration(media(id)));
                putLane(p,"v.",(Map<?,?>)args.get("vocal"),sel.isEmpty()?60001:duration(take(id,sel)));
                if(!p.equals(prev))change(p,true,true);
                break;
            case "renameTake":
                String name=((String)args.get("title")).trim();
                if(!p.containsKey(key(t))||name.isEmpty()||name.length()>120)throw new IOException("Check name");
                p.setProperty(t,name);save(p);break;
            case "deleteTake":
                if(!p.containsKey(key(t)))throw new IOException("Take missing");
                List<String> ids=new ArrayList<>(Arrays.asList(p.getProperty("takes").split(",")));
                ids.remove(t);p.setProperty("takes",String.join(",",ids));p.remove(t);
                p.remove(t+".hash");p.remove(t+".timingUs");
                if(selected.equals(t)){p.setProperty("selected","");putLane(p,"v.",edit(new Mix.Edit(0,0,0,1,false)),60001);}
                change(p,selected.equals(t),selected.equals(t));Files.delete(take(id,t).toPath());break;
            case "withdraw": change(p,false,true);break;
            case "render":
            case "bundle":
                boolean mix=method.equals("render");
                if(mix && p.containsKey("mix"))break;
                if(!mix && p.containsKey("review"))throw new IOException("Withdraw the previous package first");
                String k=mix?"mix":"review", token=UUID.randomUUID().toString();
                File file=new File(outputs,token+(mix?".wav":".zip"));
                if(mix)Mix.render(media(id),selected.isEmpty()?null:take(id,selected),lane(p,"b."),lane(p,"v."),file);
                else {
                    String title=(String)args.get("title"),credit=(String)args.get("credit");
                    Mix.bundle(asset(p,"mix"),title,credit,p.getProperty("hash"),
                            Boolean.TRUE.equals(args.get("consent")),file);
                    p.setProperty("reviewTitle",title==null?"":title.trim());
                    p.setProperty("reviewCredit",credit==null?"":credit.trim());
                }
                boolean published=false;
                try {
                    p.setProperty(k,token);p.setProperty(k+"Hash",hash(file));save(p);
                    published=true;
                } finally {
                    if(!published)Files.deleteIfExists(file.toPath());
                }
                break;
            default:throw new IOException("Unknown studio action");
        }
        return open(id);
    }
}
