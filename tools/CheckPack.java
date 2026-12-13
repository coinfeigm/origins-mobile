package com.wowee.client;
import java.io.*;
import java.nio.file.*;
public final class CheckPack {
 public static void main(String[] args) throws Exception {
  try(InputStream in=Files.newInputStream(Path.of(args[0]))) {
   PackReader.extract(in,new File(args[1]),Files.readString(Path.of("pack.sha256")).trim(),
     (n,total)->{if(n==total) System.out.println("Verified "+n+" bytes");});
  }
 }
}
