#include "../Sources/Motion.h"
#include <assert.h>
#include <stdio.h>
static void near(double x, double y) { assert(fabs(x-y)<1e-10); }
static Motion start(double x) {
    Motion m;
    motionReset(&m);
    near(motionStep(&m,x,1,101,4,true),x);
    return m;
}

int main(void) {
    assert(shouldSample(true,false,false,false,4));
    assert(!shouldSample(false,false,false,false,4));
    assert(!shouldSample(true,true,false,false,4));
    assert(!shouldSample(true,false,true,false,4));
    assert(!shouldSample(true,false,false,true,4));
    assert(!shouldSample(true,false,false,false,1));
    assert(factorTick(NAN)==40 && factorTick(INFINITY)==40);
    assert(factorTick(0)==40 && factorTick(12.1)==40);
    assert(factorTick(4.74)==47 && factorTick(4.76)==48);
    near(tickFactor(9),1);
    near(tickFactor(121),12);
    near(pageThreshold(4),6);
    near(pageThreshold(8),12);
    near(pageThreshold(12),18);
    assert(!shouldSample(true,false,false,false,12.1));
    assert(!shouldSample(true,false,false,false,NAN));
    for (int tick=10;tick<=120;tick++) for (int sign=-1;sign<=1;sign+=2) {
        Motion m=start(.5);
        double f=tickFactor(tick), d=sign*.002;
        assert(factorTick(f)==tick);
        assert(shouldSample(true,false,false,false,f)==(tick>10));
        assert(!shouldSample(false,false,false,false,f));
        assert(!shouldSample(true,true,false,false,f));
        near(motionStep(&m,.5+d,1.02,101,f,true),.5+d);
        double out=motionStep(&m,.5+2*d,1.04,101,f,true);
        near(out,.5+d+f*d);
        motionCommit(&m,out);
        near(motionStep(&m,out,1.06,101,f,true),out);
        near(motionStep(&m,out-d,1.08,101,f,true),out-d);
    }
    for (int tick=11;tick<=120;tick++) for (int sign=-1;sign<=1;sign+=2) {
        double f=tickFactor(tick), x=.5;
        Motion a=start(x);
        for(int i=1;i<=20;i++) {
            double input=x+sign*.0001;
            x=motionStep(&a,input,1+i*.02,101,f,true);
            near(x,input);
        }
        x=.5;
        a=start(x);
        int finished=0;
        for(int i=1;i<=50;i++) {
            double input=x+sign*.003;
            x=motionStep(&a,input,1+i*.02,101,f,true);
            assert((x-input)*sign>=0 && x>=0 && x<=1);
            if (fabs(x-input)>1e-10)
                assert(fabs(x-.5)*100<=pageThreshold(f)+1e-8);
            // Native motion may itself cross the threshold between samples.
            double limit=.5+sign*pageThreshold(f)/100;
            if ((input-limit)*sign>=0) {
                near(x,input);
                finished=1;
            } else if (i>1) {
                double full=input+sign*.003*(f-1);
                near(x, (full-limit)*sign>0 ? limit : full);
            }
            motionCommit(&a,x);
        }
        assert(finished);
    }
    for (int i=0;i<3;i++) {
        double invalid[]={NAN,INFINITY,12.1};
        Motion a=start(.5);
        near(motionStep(&a,.502,1.02,101,invalid[i],true),.502);
        near(motionStep(&a,.504,1.04,101,invalid[i],true),.504);
    }
    puts("PASS: 111 factor settings, bidirectional caps, slow swipes, invalid preferences");
    for(int tick=11;tick<=120;tick++) for(int sign=-1;sign<=1;sign+=2) {
        double f=tickFactor(tick), d=sign*.002, small=sign*.0001;
        Motion precise=start(.5);
        motionStep(&precise,.5+d,1.02,101,f,true);
        near(motionStep(&precise,.5+d+small,1.04,101,f,true),.5+d+small);
        near(motionStep(&precise,.5+d+2*small,1.06,101,f,true),.5+d+2*small);
        // A smooth inertial tail keeps the earlier peak even below 1 page/s.
        Motion glide=start(.5);
        double x=.5;
        double speeds[]={8,6,4,2,1.4,.9,.6,.4,.25};
        for(int i=0;i<9;i++){
            double step=sign*speeds[i]*.02/100;
            double y=motionStep(&glide,x+step,1+(i+1)*.02,101,f,true);
            near(y,x+step*(i?f:1));
            motionCommit(&glide,x=y);
        }
    }
    puts("PASS: sudden precision move and gradual inertial tails, both directions");
    Motion m=start(.2);
    near(motionStep(&m,.2001,1.02,101,4,true),.2001);
    near(motionStep(&m,.2002,1.04,101,4,true),.2002);
    near(motionStep(&m,.6,1.06,101,4,true),.6);
    near(motionStep(&m,.602,1.08,101,4,true),.602);
    near(motionStep(&m,.604,1.10,101,4,false),.604);
    near(motionStep(&m,.606,1.12,101,4,true),.606);
    near(motionStep(&m,.608,1.30,101,4,true),.608);
    near(motionStep(&m,.610,1.32,1,4,true),.610);
    motionReset(&m);
    near(motionStep(&m,.47,1.34,101,4,true),.47);
    m=start(.2);
    double x=.2;
    for(int i=1;i<=4;i++){
        x=motionStep(&m,x+.005,1+i*.02,101,4,true);
        motionCommit(&m,x);
    }
    near(x,.26);
    near(motionStep(&m,.265,1.10,101,4,true),.265);
    m=start(.995);
    near(motionStep(&m,.997,1.02,101,4,true),.997);
    near(motionStep(&m,.999,1.04,101,4,true),1);
    puts("PASS: sampling gates, speed, direction, readback, guards, restarts, range and cap");
}
