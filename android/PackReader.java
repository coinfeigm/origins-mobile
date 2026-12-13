package com.wowee.client;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.HashSet;
import java.util.Set;

// Sequential, bounded import. The launcher never opens a partially verified data tree.
final class PackReader {
    interface Progress { void update(long copied, long total); }
    static void extract(InputStream stream, File output, String expected, Progress progress) throws Exception {
        if (!output.mkdir()) throw new IOException("Cannot create staging folder");
        MessageDigest hash = MessageDigest.getInstance("SHA-256");
        DataInputStream input = new DataInputStream(new DigestInputStream(new BufferedInputStream(stream,262144),hash));
        byte[] magic=new byte[8];
        input.readFully(magic);
        int count=input.readInt();
        long total=input.readLong();
        if (!"ORIG335A".equals(new String(magic,StandardCharsets.US_ASCII)) ||
            count<1 || count>240000 || total<1 || total>22000000000L)
            throw new IOException("Choose the Origins WotLK data file");
        if(output.getUsableSpace()<total+1500000000L) throw new IOException("Free at least 15 GiB before importing");
        Set<String> required=new HashSet<>();
        required.add("manifest.json");
        required.add("dbfilesclient/spell.dbc");
        required.add("interface/framexml/framexml.toc");
        required.add("world/maps/northrend/northrend.wdt");
        byte[] buf=new byte[131072];
        long copied=0, next=0;
        File previous=null;
        for(int n=0;n<count;n++){
            if(Thread.currentThread().isInterrupted()) throw new InterruptedIOException("Import cancelled");
            int length=input.readUnsignedShort(), left=input.readInt();
            if(length==0 || length>512 || left<0 || left>268435456 || copied+left>total)
                throw new IOException("Invalid file header");
            byte[] name=new byte[length];
            input.readFully(name);
            String path=new String(name,StandardCharsets.US_ASCII);
            if(path.startsWith("/") || path.contains("\\") || path.indexOf(0)>=0 ||
               path.contains(":") || path.contains("//") || ("/"+path+"/").contains("/../") ||
               ("/"+path+"/").contains("/./")) throw new IOException("Invalid file path");
            File file=new File(output,path), parent=file.getParentFile();
            if(!parent.equals(previous)){
                if(!parent.isDirectory() && !parent.mkdirs()) throw new IOException("Cannot create asset folder");
                previous=parent;
            }
            try(OutputStream sink=new FileOutputStream(file)){
                while(left>0){
                    int len=Math.min(left,buf.length);
                    input.readFully(buf,0,len);
                    sink.write(buf,0,len);
                    copied+=len;
                    left-=len;
                }
            }
            required.remove(path);
            if(copied>=next){progress.update(copied,total);next=copied+16777216;}
        }
        if(copied!=total || !required.isEmpty() || input.read()!=-1) throw new IOException("Incomplete game data");
        StringBuilder actual=new StringBuilder();
        for(byte b:hash.digest()) actual.append(String.format("%02x",b&255));
        if(!expected.equals(actual.toString())) throw new IOException("Data checksum mismatch. Check your copy.");
        progress.update(total,total);
    }
}
