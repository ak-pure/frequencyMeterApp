#include <avr/io.h>
#include <avr/interrupt.h>
#include <util/delay.h>
#include <stdio.h>

#define F_CPU 16000000UL
#define BAUD 9600
#define MYUBRR F_CPU/16/BAUD-1

volatile uint32_t pulse_count = 0;
volatile uint8_t update_flag = 0;
volatile uint8_t measurement_interval = 0; // 0=1s, 1=0.1s, 2=0.01s

void USART_Init(unsigned int ubrr) {
    UBRRH = (unsigned char)(ubrr>>8);
    UBRRL = (unsigned char)ubrr;
    UCSRB = (1<<RXEN)|(1<<TXEN);
    UCSRC = (1<<URSEL)|(3<<UCSZ0);
}

void USART_Transmit(unsigned char data) {
    while (!(UCSRA & (1<<UDRE)));
    UDR = data;
}

void USART_TransmitString(char* str) {
    while(*str) {
        USART_Transmit(*str++);
    }
}

ISR(TIMER1_OVF_vect) {
    update_flag = 1;
}

ISR(INT0_vect) {
    pulse_count++;
}

void set_measurement_interval(uint8_t interval) {
    measurement_interval = interval;
    TCNT1 = 0; // Reset timer counter
    
    switch(interval) {
        case 0: // 1 second (65536 / (16000000/256) = 1.048576s)
            TCCR1B = (1<<CS12); // 256 prescaler
            break;
        case 1: // 0.1 second (65536 / (16000000/64) = 0.262144s)
            TCCR1B = (1<<CS11)|(1<<CS10); // 64 prescaler
            OCR1A = 24999; // 0.1s with 64 prescaler
            break;
        case 2: // 0.01 second (65536 / (16000000/8) = 0.032768s)
            TCCR1B = (1<<CS11); // 8 prescaler
            OCR1A = 19999; // 0.01s with 8 prescaler
            break;
    }
}

void init_frequency_counter() {
    // Timer1 for gate time
    TCCR1A = 0;
    set_measurement_interval(0); // Default to 1 second
    TIMSK = (1<<TOIE1); // Overflow interrupt
    
    // INT0 for pulse counting (rising edge)
    GICR = (1<<INT0);
    MCUCR = (1<<ISC00)|(1<<ISC01); // Rising edge trigger
}

int main(void) {
    USART_Init(MYUBRR);
    init_frequency_counter();
    sei(); // Enable global interrupts
    
    char buffer[20];
    uint8_t last_interval = 255; // Invalid value to force initial update
    
    while(1) {
        // Check for interval change command
        if(UCSRA & (1<<RXC)) {
            char cmd = UDR;
            if(cmd >= '0' && cmd <= '2') {
                set_measurement_interval(cmd - '0');
            }
        }
        
        if(update_flag) {
            cli();
            uint32_t count = pulse_count;
            pulse_count = 0;
            sei();
            
            update_flag = 0;
            
            // Calculate frequency based on interval
            float frequency;
            switch(measurement_interval) {
                case 0: frequency = count / 1.0; break;     // 1s
                case 1: frequency = count / 0.1; break;     // 0.1s
                case 2: frequency = count / 0.01; break;    // 0.01s
            }
            
            sprintf(buffer, "%.2f\n", frequency);
            USART_TransmitString(buffer);
        }
        _delay_ms(10);
    }
}