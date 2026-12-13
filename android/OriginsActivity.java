package com.wowee.client;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.*;
import java.io.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicBoolean;

public final class OriginsActivity extends Activity {
    private static final AtomicBoolean importing=new AtomicBoolean();
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private File root;
    private TextView status;
    private Button choose;
    private ProgressBar bar;
    private boolean busy;
    private static final String DIGEST="PACK_SHA256";

    private TextView line(LinearLayout layout,String s,int sp,int color) {
        TextView v=new TextView(this);
        v.setText(s);v.setGravity(Gravity.CENTER);v.setTextSize(sp);v.setTextColor(color);
        v.setPadding(14,10,14,10);layout.addView(v);
        return v;
    }
    @Override public void onCreate(Bundle state){
        super.onCreate(state);
        root=getExternalFilesDir(null);
        if(root==null)root=getFilesDir();
        if(new File(root,"Data/expansions/wotlk/manifest.json").isFile()){play();return;}
        ScrollView screen=new ScrollView(this);
        screen.setBackgroundColor(Color.rgb(10,21,31));
        screen.setFillViewport(true);
        LinearLayout body=new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL); body.setGravity(Gravity.CENTER);
        body.setPadding(54,32,54,32);
        screen.addView(body);
        line(body,"ORIGINS    /    MOBILE",16,0xff71e4d1);
        line(body,"Import game data",28,Color.WHITE);
        status=line(body,"Choose Origins-WotLK.origins from your phone.\nAllow 15 GiB free in addition to the selected file.",16,0xffc8d8df);
        bar=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);
        bar.setMax(1000);body.addView(bar,-1,-2);
        choose=new Button(this);
        choose.setText("Choose data file");
        choose.setOnClickListener(v->startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"),33));
        body.addView(choose);
        line(body,"play.originswow.asia    /    WotLK 3.3.5a",13,0xff8ea9bc);
        setContentView(screen);
    }
    private void play(){startActivity(new Intent(this,WoweeActivity.class));finish();}
    private static void clean(File f) throws IOException {
        if(!f.exists())return;
        File[] children=f.listFiles();
        if(children!=null)for(File child:children)clean(child);
        if(!f.delete())throw new IOException("Cannot clear previous incomplete import");
    }
    @Override protected void onActivityResult(int request,int result,Intent intent){
        super.onActivityResult(request,result,intent);
        if(request!=33 || result!=RESULT_OK || intent==null || intent.getData()==null)return;
        Uri uri=intent.getData();
        if(!importing.compareAndSet(false,true)){status.setText("An import is still closing. Try again shortly.");return;}
        busy=true;
        choose.setEnabled(false);
        status.setText("Preparing files. Keep Origins open.");
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        worker.execute(()->{
            File stage=new File(root,".origins-import");
            try{
                clean(stage);
                try(InputStream in=getContentResolver().openInputStream(uri)){
                    if(in==null)throw new IOException("Cannot open selected file");
                    PackReader.extract(in,stage,DIGEST,(done,total)->{
                        int amount=(int)(done*1000/total);
                        runOnUiThread(()->{bar.setProgress(amount);status.setText("Importing "+amount/10+"%   /   Keep Origins open");});
                    });
                }
                File dest=new File(root,"Data/expansions/wotlk");
                if(!dest.getParentFile().isDirectory() && !dest.getParentFile().mkdirs())throw new IOException("Storage is unavailable");
                if(dest.exists() || !stage.renameTo(dest))throw new IOException("Cannot activate the data folder");
                runOnUiThread(()->{if(!isDestroyed() && !isFinishing())play();});
            }catch(Exception e){
                try{clean(stage);}catch(IOException ignored){}
                runOnUiThread(()->{busy=false;choose.setEnabled(true);bar.setProgress(0);
                    getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                    status.setText("Import failed. "+(e.getMessage()==null?"Check the selected file.":e.getMessage()));});
            }finally{importing.set(false);}
        });
    }
    @Override public void onBackPressed(){if(!busy)super.onBackPressed();}
    @Override protected void onDestroy(){worker.shutdownNow();super.onDestroy();}
}
