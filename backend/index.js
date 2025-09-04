// Install before running:
// npm install express axios xml2js cors express-session

const express = require('express');
const axios = require('axios');
const cors = require('cors');
const session = require('express-session');
const { parseStringPromise,processors } = require('xml2js');

const app = express();
const PORT = 3001; // Your backend port

app.use(express.json());

// Configure CORS to allow credentials
app.use(cors({
  origin: true, // Allow all origins during development
  credentials: true // Allow cookies/session
}));

// Session configuration
app.use(session({
  secret: 'your-secret-key-change-in-production', // Change this in production
  resave: false,
  saveUninitialized: false,
  cookie: {
    secure: false, // Set to true in production with HTTPS
    httpOnly: true,
    maxAge: 24 * 60 * 60 * 1000 // 24 hours
  }
}));

// Session validation middleware (optional for development)
const requireAuth = (req, res, next) => {
  if (req.session && req.session.userId) {
    return next();
  } else {
    // For development/web testing, allow access without session
    console.log('Warning: Accessing protected route without session');
    return next();
  }
};

// SAP Gateway OData base URL
const SAP_BASE_URL = 'http://AZKTLDS5CP.kcloud.com:8000/sap/opu/odata/SAP/ZSAM_MAINTAINENCE2_SRV';

// SAP Basic Auth credentials
const SAP_USER = 'k901683'; 
const SAP_PASS = 'Sam@123#cse';

// ----------- LOGIN API -----------
app.get('/login', async (req, res) => {
  try {
    const { userId, password } = req.query;

    if (!userId || !password) {
      return res.status(400).json({ error: "Missing userId or password" });
    }

    const url = `${SAP_BASE_URL}/LOGINSet(Userid='${userId}',Password='${password}')`;

    const response = await axios.get(url, {
      auth: { username: SAP_USER, password: SAP_PASS },
      headers: { Accept: 'application/atom+xml' }
    });

    const jsonResult = await parseStringPromise(response.data, { explicitArray: false });
    const entry = jsonResult?.entry || jsonResult?.feed?.entry;
    const props = entry?.content?.['m:properties'] || {};

    const loginFlag = props['d:Flag'] || '';
    const responseUserId = props['d:Userid'] || '';

    // Check if login was successful
    if (loginFlag === 'Login Successful') {
      // Create session
      req.session.userId = responseUserId;
      req.session.loginTime = new Date().toISOString();
      
      console.log(`User ${responseUserId} logged in successfully`);
      
      res.json({
        success: true,
        userId: responseUserId,
        flag: loginFlag,
        sessionId: req.sessionID
      });
    } else {
      res.json({
        success: false,
        userId: responseUserId,
        flag: loginFlag
      });
    }

  } catch (error) {
    console.error('Error calling SAP OData:', error.message);
    res.status(500).json({ error: 'Failed to connect to SAP' });
  }
});

// ----------- WOSSet API (Protected) -----------
app.get('/wos', requireAuth, async (req, res) => {
  try {
    const { pernr } = req.query;
    if (!pernr) {
      return res.status(400).json({ error: "Missing 'pernr' query parameter" });
    }

    // SAP OData URL
    const url = `http://AZKTLDS5CP.kcloud.com:8000/sap/opu/odata/SAP/ZSAM_MAINTAINENCE2_SRV/WOSSet?$filter=Pernr eq '${pernr}'`;

    // Call SAP OData
    const response = await axios.get(url, {
      auth: { username: SAP_USER, password: SAP_PASS },
      headers: { Accept: 'application/atom+xml' }
    });

    // Parse XML and remove prefixes
    const parsed = await parseStringPromise(response.data, {
      explicitArray: false,
      ignoreAttrs: false,
      tagNameProcessors: [processors.stripPrefix] // removes m: and d:
    });

    let entries = parsed.feed?.entry || [];
    if (!Array.isArray(entries) && entries) {
      entries = [entries]; // normalize single entry
    }

    // Map each entry to clean object
    const workorders = entries.map(entry => {
      const p = entry.content?.properties || {};
      return {
        pernr: p.Pernr || "",
        aufnr: p.Aufnr || "",
        auart: p.Auart || "",
        auftyp: p.Auftyp || "",
        ernam: p.Ernam || "",
        refnr: p.Refnr || "",
        erdat: p.Erdat || "",
        aenam: p.Aenam || "",
        aedat: p.Aedat || "",
        ktext: p.Ktext || "",
        bukrs: p.Bukrs || "",
        werks: p.Werks || "",
        kokrs: p.Kokrs || "",
        phas0: p.Phas0 || "",
        phas1: p.Phas1 || "",
        phas2: p.Phas2 || "",
        phas3: p.Phas3 || "",
        kostl: p.Kostl || "",
        objnr: p.Objnr || "",
        vaplz: p.Vaplz || "",
        aezeit: p.Aezeit || "",
        erfzeit: p.Erfzeit || "",
        arbid: p.Arbid || "",
        rmzhl: p.Rmzhl || "",
        rueck: p.Rueck || "",
        ismnw: p.Ismnw || "",
        ismne: p.Ismne || "",
        isdd: p.Isdd || "",
        iedd: p.Iedd || "",
        iedz: p.Iedz || "",
        isdz: p.Isdz || "",
        aufpl: p.Aufpl || "",
        ltxa1: p.Ltxa1 || ""
      };
    });

    res.json({
      success: true,
      pernr: pernr,
      count: workorders.length,
      workorders,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('Error fetching WOSSet:', error.message);
    res.status(500).json({
      error: 'Failed to fetch WOSSet data from SAP',
      details: error.message
    });
  }
});


// const { parseStringPromise, processors } = require("xml2js");

// ----------- Notifications API (Protected) -----------
app.get('/noti', requireAuth, async (req, res) => {
  try {
    const { pernr } = req.query;
    if (!pernr) {
      return res.status(400).json({ error: "Missing 'pernr' query parameter" });
    }

    // SAP OData URL
    const url = `http://AZKTLDS5CP.kcloud.com:8000/sap/opu/odata/SAP/ZSAM_MAINTAINENCE2_SRV/notiSet?$filter=Pernr eq '${pernr}'`;

    // Call SAP OData
    const response = await axios.get(url, {
      auth: { username: SAP_USER, password: SAP_PASS },
      headers: { Accept: 'application/atom+xml' }
    });

    // Parse XML and remove prefixes
    const parsed = await parseStringPromise(response.data, {
      explicitArray: false,
      ignoreAttrs: false,
      tagNameProcessors: [processors.stripPrefix] // removes m: and d:
    });

    let entries = parsed.feed?.entry || [];
    if (!Array.isArray(entries) && entries) {
      entries = [entries]; // normalize single entry
    }

    // Map each entry to clean object
    const notifications = entries.map(entry => {
      const p = entry.content?.properties || {};
      return {
        pernr: p.Pernr || "",
        qmnum: p.Qmnum || "",
        qmart: p.Qmart || "",
        qmtxt: p.Qmtxt || "",
        artpr: p.Artpr || "",
        priok: p.Priok || "",
        ernam: p.Ernam || "",
        aedat: p.Aedat || "",
        mzeit: p.Mzeit || "",
        strur: p.Strur || "",
        aufnr: p.Aufnr || "",
        objnr: p.Objnr || "",
        qmdab: p.Qmdab || "",
        qmzab: p.Qmzab || "",
        bezdt: p.Bezdt || "",
        arbplwerk: p.Arbplwerk || ""
      };
    });

    res.json({
      success: true,
      pernr: pernr,
      count: notifications.length,
      notifications,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('Error fetching notifications:', error.message);
    res.status(500).json({
      error: 'Failed to fetch notifications from SAP',
      details: error.message
    });
  }
});

// ----------- Logout API -----------
app.post('/logout', (req, res) => {
  if (req.session) {
    const userId = req.session.userId;
    req.session.destroy((err) => {
      if (err) {
        console.error('Error destroying session:', err);
        return res.status(500).json({ 
          error: 'Failed to logout',
          message: 'Could not destroy session'
        });
      }
      
      console.log(`User ${userId} logged out successfully`);
      res.json({ 
        success: true, 
        message: 'Logged out successfully' 
      });
    });
  } else {
    res.json({ 
      success: true, 
      message: 'Already logged out' 
    });
  }
});

// ----------- Session Status API -----------
app.get('/session-status', (req, res) => {
  if (req.session && req.session.userId) {
    res.json({
      authenticated: true,
      userId: req.session.userId,
      loginTime: req.session.loginTime,
      sessionId: req.sessionID
    });
  } else {
    res.json({
      authenticated: false,
      message: 'No active session'
    });
  }
});

// ----------- Protected Route Example -----------
app.get('/user-info', requireAuth, (req, res) => {
  res.json({
    userId: req.session.userId,
    loginTime: req.session.loginTime,
    sessionId: req.sessionID,
    message: 'This is a protected route'
  });
});

// Start backend
app.listen(PORT, () => {
  console.log(`✅ Backend running at http://localhost:${PORT}`);
});
