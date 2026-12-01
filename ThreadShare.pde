import java.net.*;
import java.io.*;
import java.util.Base64;

// ================= KONFIGURASI API =================
String THREADS_USER_ID = "ID_USER";
String THREADS_ACCESS_TOKEN = "TOKEN_API";
String IMGBB_API_KEY = "IMGB_API";
// ===================================================

String statusUpload = "";
boolean sedangMengirim = false;

// Panggil fungsi ini saat tombol SHARE diklik
void bagikanKeThreads(String ekspresiSaatIni) {
  if (sedangMengirim) return;
  
  String namaFile = "smilie_capture.png";
  saveFrame(namaFile); // Simpan tampilan layar saat ini
  
  sedangMengirim = true;
  statusUpload = "Mengunggah gambar & memposting ke Threads...";
  
  // Jalankan di thread terpisah agar kamera tidak macet saat upload
  final String eks = ekspresiSaatIni;
  new Thread(new Runnable() {
    public void run() {
      try {
        File fileGambar = new File(sketchPath(namaFile));
        
        // 1. Upload ke ImgBB untuk dapat URL gambar publik
        String imageUrl = uploadKeImgBB(fileGambar, IMGBB_API_KEY);
        if (imageUrl == null) {
          statusUpload = "Gagal upload gambar ke hosting!";
          sedangMengirim = false;
          return;
        }
        
        // 2. Buat Media Container di Threads
        String caption = "My current mood detected by Smile-O-Mat: " + eks + " #SmileOMat #Processing";
        String creationId = buatContainerThreads(imageUrl, caption);
        if (creationId == null) {
          statusUpload = "Gagal membuat container Threads (cek Token/ID)!";
          sedangMengirim = false;
          return;
        }
        
        // Jeda 3 detik agar server Meta selesai memproses gambar
        Thread.sleep(3000);
        
        // 3. Publish ke Feed Threads
        boolean sukses = publishThreads(creationId);
        if (sukses) {
          statusUpload = "BERHASIL! Terposting ke Threads!";
        } else {
          statusUpload = "Gagal mempublikasikan postingan.";
        }
      } catch (Exception e) {
        e.printStackTrace();
        statusUpload = "Error: " + e.getMessage();
      }
      sedangMengirim = false;
    }
  }).start();
}

String uploadKeImgBB(File file, String apiKey) throws Exception {
  byte[] bytes = java.nio.file.Files.readAllBytes(file.toPath());
  String base64Image = Base64.getEncoder().encodeToString(bytes);
  
  String data = "key=" + URLEncoder.encode(apiKey, "UTF-8") + 
                "&image=" + URLEncoder.encode(base64Image, "UTF-8");
                
  String respon = kirimPostRequest("https://api.imgbb.com/1/upload", data);
  JSONObject json = parseJSONObject(respon);
  if (json != null && json.getBoolean("success")) {
    return json.getJSONObject("data").getString("url");
  }
  return null;
}

String buatContainerThreads(String imageUrl, String caption) throws Exception {
  String endpoint = "https://graph.threads.net/v1.0/" + THREADS_USER_ID + "/threads";
  String data = "media_type=IMAGE" +
                "&image_url=" + URLEncoder.encode(imageUrl, "UTF-8") +
                "&text=" + URLEncoder.encode(caption, "UTF-8") +
                "&access_token=" + URLEncoder.encode(THREADS_ACCESS_TOKEN, "UTF-8");
                
  String respon = kirimPostRequest(endpoint, data);
  JSONObject json = parseJSONObject(respon);
  if (json != null && json.hasKey("id")) {
    return json.getString("id");
  }
  println("Error Container: " + respon);
  return null;
}

boolean publishThreads(String creationId) throws Exception {
  String endpoint = "https://graph.threads.net/v1.0/" + THREADS_USER_ID + "/threads_publish";
  String data = "creation_id=" + URLEncoder.encode(creationId, "UTF-8") +
                "&access_token=" + URLEncoder.encode(THREADS_ACCESS_TOKEN, "UTF-8");
                
  String respon = kirimPostRequest(endpoint, data);
  JSONObject json = parseJSONObject(respon);
  if (json != null && json.hasKey("id")) {
    return true;
  }
  println("Error Publish: " + respon);
  return false;
}

String kirimPostRequest(String targetUrl, String urlParameters) throws Exception {
  URL url = new URL(targetUrl);
  HttpURLConnection conn = (HttpURLConnection) url.openConnection();
  conn.setRequestMethod("POST");
  conn.setDoOutput(true);
  conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
  
  OutputStream os = conn.getOutputStream();
  os.write(urlParameters.getBytes("UTF-8"));
  os.flush();
  os.close();
  
  InputStream is = (conn.getResponseCode() >= 400) ? conn.getErrorStream() : conn.getInputStream();
  BufferedReader br = new BufferedReader(new InputStreamReader(is, "UTF-8"));
  StringBuilder response = new StringBuilder();
  String line;
  while ((line = br.readLine()) != null) {
    response.append(line);
  }
  br.close();
  return response.toString();
}
