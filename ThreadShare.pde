import java.net.*;
import java.io.*;
import java.nio.file.Files;

String MASTODON_INSTANCE = "https://mastodon.social"; 
String MASTODON_ACCESS_TOKEN = "Token Mastodon";
String statusUpload = "";
boolean sedangMengirim = false;

// Dipanggil saat tombol SHARE diklik
void bagikanKeThreads(String ekspresiSaatIni) {
  if (sedangMengirim || sedangCapture) return;
  
  ekspresiUntukUpload = ekspresiSaatIni;
  sedangCapture = true;
}

// Dipanggil otomatis di akhir draw() setelah avatar digambar bersih di tengah layar
void mulaiUploadKeMastodon(String ekspresiSaatIni) {
  String namaFile = "smilie_capture.png";
  
  sedangMengirim = true;
  statusUpload = "Mengunggah gambar & memposting ke Mastodon...";
  
  final String eks = ekspresiSaatIni;
  new Thread(new Runnable() {
    public void run() {
      try {
        File fileGambar = new File(sketchPath(namaFile));
        
        //Upload gambar langsung ke server Mastodon
        String mediaId = uploadKeMastodon(fileGambar);
        if (mediaId == null) {
          statusUpload = "Gagal upload gambar ke Mastodon (cek Token)!";
          sedangMengirim = false;
          return;
        }
        
        //Posting status beserta media_id ke Mastodon
        String caption = "My current mood detected by Smile-O-Mat: " + eks + " #SmileOMat #Processing";
        boolean sukses = postingKeMastodon(caption, mediaId);
        if (sukses) {
          statusUpload = "BERHASIL! Terposting ke Mastodon!";
        } else {
          statusUpload = "Gagal mempublikasikan status.";
        }
      } catch (Exception e) {
        e.printStackTrace();
        statusUpload = "Error: " + e.getMessage();
      }
      sedangMengirim = false;
    }
  }).start();
}

String uploadKeMastodon(File file) throws Exception {
  String boundary = "----SmileOMatBoundary" + System.currentTimeMillis();
  URL url = new URL(MASTODON_INSTANCE + "/api/v2/media");
  HttpURLConnection conn = (HttpURLConnection) url.openConnection();
  conn.setRequestMethod("POST");
  conn.setDoOutput(true);
  conn.setRequestProperty("Authorization", "Bearer " + MASTODON_ACCESS_TOKEN);
  conn.setRequestProperty("Content-Type", "multipart/form-data; boundary=" + boundary);
  
  OutputStream os = conn.getOutputStream();
  PrintWriter writer = new PrintWriter(new OutputStreamWriter(os, "UTF-8"), true);
  
  // Kirim file gambar
  writer.append("--" + boundary).append("\r\n");
  writer.append("Content-Disposition: form-data; name=\"file\"; filename=\"" + file.getName() + "\"").append("\r\n");
  writer.append("Content-Type: image/png").append("\r\n\r\n");
  writer.flush();
  
  Files.copy(file.toPath(), os);
  os.flush();
  
  writer.append("\r\n--" + boundary + "--").append("\r\n");
  writer.close();
  
  int code = conn.getResponseCode();
  InputStream is = (code >= 400) ? conn.getErrorStream() : conn.getInputStream();
  String respon = bacaStream(is);
  
  JSONObject json = parseJSONObject(respon);
  if (json != null && json.hasKey("id")) {
    return json.getString("id");
  }
  println("Error Media Mastodon: " + respon);
  return null;
}

boolean postingKeMastodon(String statusText, String mediaId) throws Exception {
  URL url = new URL(MASTODON_INSTANCE + "/api/v1/statuses");
  HttpURLConnection conn = (HttpURLConnection) url.openConnection();
  conn.setRequestMethod("POST");
  conn.setDoOutput(true);
  conn.setRequestProperty("Authorization", "Bearer " + MASTODON_ACCESS_TOKEN);
  conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
  
  String data = "status=" + URLEncoder.encode(statusText, "UTF-8") +
                "&media_ids[]=" + URLEncoder.encode(mediaId, "UTF-8");
                
  OutputStream os = conn.getOutputStream();
  os.write(data.getBytes("UTF-8"));
  os.flush();
  os.close();
  
  int code = conn.getResponseCode();
  InputStream is = (code >= 400) ? conn.getErrorStream() : conn.getInputStream();
  String respon = bacaStream(is);
  
  JSONObject json = parseJSONObject(respon);
  if (json != null && json.hasKey("id")) {
    return true;
  }
  println("Error Status Mastodon: " + respon);
  return false;
}

String bacaStream(InputStream is) throws Exception {
  if (is == null) return "";
  BufferedReader br = new BufferedReader(new InputStreamReader(is, "UTF-8"));
  StringBuilder sb = new StringBuilder();
  String line;
  while ((line = br.readLine()) != null) {
    sb.append(line);
  }
  br.close();
  return sb.toString();
}
